/*
    SPDX-FileCopyrightText: 2018 Roman Gilg <subdiff@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "kwin_wl_backend.h"

#include <algorithm>

#include <KLocalizedString>
#include <KSharedConfig>

#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusReply>
#include <QKeySequence>
#include <QStringList>

#include "logging.h"
#include "rawaccel/accel-classic.hpp"
#include "rawaccel/accel-jump.hpp"
#include "rawaccel/accel-natural.hpp"
#include "rawaccel/accel-noaccel.hpp"
#include "rawaccel/accel-power.hpp"
#include "rawaccel/accel-synchronous.hpp"
#include "rawaccel/rawaccel-base.hpp"

KWinWaylandBackend::KWinWaylandBackend()
    : InputBackend()
    , m_deviceManager(new QDBusInterface(QStringLiteral("org.kde.KWin"),
                                         QStringLiteral("/org/kde/KWin/InputDevice"),
                                         QStringLiteral("org.kde.KWin.InputDeviceManager"),
                                         QDBusConnection::sessionBus(),
                                         this))
{
    findDevices();

    m_deviceManager->connection().connect(QStringLiteral("org.kde.KWin"),
                                          QStringLiteral("/org/kde/KWin/InputDevice"),
                                          QStringLiteral("org.kde.KWin.InputDeviceManager"),
                                          QStringLiteral("deviceAdded"),
                                          this,
                                          SLOT(onDeviceAdded(QString)));
    m_deviceManager->connection().connect(QStringLiteral("org.kde.KWin"),
                                          QStringLiteral("/org/kde/KWin/InputDevice"),
                                          QStringLiteral("org.kde.KWin.InputDeviceManager"),
                                          QStringLiteral("deviceRemoved"),
                                          this,
                                          SLOT(onDeviceRemoved(QString)));

    connect(this, &InputBackend::buttonMappingChanged, this, &InputBackend::needsSaveChanged);
}

KWinWaylandBackend::~KWinWaylandBackend()
{
}

void KWinWaylandBackend::findDevices()
{
    QStringList devicesSysNames;
    const QVariant replyDevicesSysNames = m_deviceManager->property("devicesSysNames");
    if (replyDevicesSysNames.isValid()) {
        qCDebug(KCM_MOUSE) << "Devices list received successfully from KWin.";
        devicesSysNames = replyDevicesSysNames.toStringList();
    } else {
        qCCritical(KCM_MOUSE) << "Error on receiving device list from KWin.";
        m_errorString = i18n("Querying input devices failed. Please reopen this settings module.");
        return;
    }

    for (const QString &sn : std::as_const(devicesSysNames)) {
        QDBusInterface deviceIface(QStringLiteral("org.kde.KWin"),
                                   QStringLiteral("/org/kde/KWin/InputDevice/") + sn,
                                   QStringLiteral("org.kde.KWin.InputDevice"),
                                   QDBusConnection::sessionBus(),
                                   this);
        QVariant reply = deviceIface.property("pointer");
        if (reply.isValid() && reply.toBool()) {
            reply = deviceIface.property("touchpad");
            if (reply.isValid() && reply.toBool()) {
                continue;
            }

            auto dev = std::make_unique<KWinWaylandDevice>(sn);
            if (!dev->init()) {
                qCCritical(KCM_MOUSE) << "Error on creating device object" << sn;
                m_errorString = i18n("Critical error on reading fundamental device infos of %1.", sn);
                return;
            }
            connect(dev.get(), &KWinWaylandDevice::needsSaveChanged, this, &InputBackend::needsSaveChanged);
            qCDebug(KCM_MOUSE).nospace() << "Device found: " << dev->name() << " (" << dev->sysName() << ")";
            m_devices.push_back(std::move(dev));
        }
    }
}

bool KWinWaylandBackend::forAllDevices(bool (KWinWaylandDevice::*f)()) const
{
    bool ok = true;
    for (const auto &device : std::as_const(m_devices)) {
        ok &= (device.get()->*f)();
    }
    return ok;
}

KConfigGroup KWinWaylandBackend::mouseButtonRebindsConfigGroup()
{
    return KSharedConfig::openConfig(u"kcminputrc"_s)->group(u"ButtonRebinds"_s).group(u"Mouse"_s);
}

bool KWinWaylandBackend::save()
{
    KConfigGroup buttonGroup = mouseButtonRebindsConfigGroup();

    for (const auto &[buttonName, variant] : std::as_const(m_buttonMapping).asKeyValueRange()) {
        if (const auto keySequence = variant.value<QKeySequence>(); !keySequence.isEmpty()) {
            const auto value = QStringList{u"Key"_s, keySequence.toString(QKeySequence::PortableText)};
            buttonGroup.writeEntry(buttonName, value, KConfig::Notify);
        } else {
            buttonGroup.deleteEntry(buttonName, KConfig::Notify);
        }
    }

    return forAllDevices(&KWinWaylandDevice::save);
}

bool KWinWaylandBackend::load()
{
    m_loadedButtonMapping.clear();
    const KConfigGroup buttonGroup = mouseButtonRebindsConfigGroup();

    for (int i = 1; i <= 24; ++i) {
        const auto buttonName = QLatin1String("ExtraButton%1").arg(QString::number(i));
        const auto entry = buttonGroup.readEntry(buttonName, QStringList());
        if (entry.size() == 2 && entry.first() == QLatin1String("Key")) {
            if (const auto keySequence = QKeySequence::fromString(entry.at(1), QKeySequence::PortableText); !keySequence.isEmpty()) {
                m_loadedButtonMapping.insert(buttonName, keySequence);
            }
        }
    }
    setButtonMapping(m_loadedButtonMapping);

    return forAllDevices(&KWinWaylandDevice::init);
}

bool KWinWaylandBackend::defaults()
{
    return forAllDevices(&KWinWaylandDevice::defaults);
}

bool KWinWaylandBackend::isSaveNeeded() const
{
    return m_buttonMapping != m_loadedButtonMapping || std::ranges::any_of(std::as_const(m_devices), [](const std::unique_ptr<KWinWaylandDevice> &device) {
               return device->isSaveNeeded();
           });
}

QVariantMap KWinWaylandBackend::buttonMapping() const
{
    return m_buttonMapping;
}

void KWinWaylandBackend::setButtonMapping(const QVariantMap &mapping)
{
    if (m_buttonMapping != mapping) {
        m_buttonMapping = mapping;
        Q_EMIT buttonMappingChanged();
    }
}

QVariantMap KWinWaylandBackend::computeAccelerationGraphs(const AccelerationFunction accelerationFunction,
                                                          const bool gain,
                                                          const double inputOffset,
                                                          const double outputOffset,
                                                          const double acceleration,
                                                          const double decayRate,
                                                          const double gamma,
                                                          const double motivity,
                                                          const double power,
                                                          const double scale,
                                                          const double exponent,
                                                          const double limit,
                                                          const double syncSpeed,
                                                          const double smooth,
                                                          const double capInput,
                                                          const double capOutput,
                                                          const AccelerationCapType capType,
                                                          const QList<double> &lookUpTablePoints,
                                                          const double lookUpTableStepSize)
{
    constexpr qsizetype LIBINPUT_ACCEL_NPOINTS_MAX = 64;
    QList<double> sensitivityPoints{};
    QList<double> velocityPoints{};
    QList<double> gainPoints{};
    sensitivityPoints.reserve(LIBINPUT_ACCEL_NPOINTS_MAX);
    velocityPoints.reserve(LIBINPUT_ACCEL_NPOINTS_MAX);
    gainPoints.reserve(LIBINPUT_ACCEL_NPOINTS_MAX);

    rawaccel::accel_args args{
        .gain = gain,

        .input_offset = inputOffset,
        .output_offset = outputOffset,
        .acceleration = acceleration,
        .decay_rate = decayRate,
        .gamma = gamma,
        .motivity = motivity,
        .exponent_classic = power,
        .scale = scale,
        .exponent_power = exponent,
        .limit = limit,
        .sync_speed = syncSpeed,
        .smooth = smooth,

        .cap = {capInput, capOutput},
    };

    switch (capType) {
    case (AccelerationCapType::Input):
        args.cap.y = 1.5;
        args.cap_mode = rawaccel::cap_mode::in;
        break;
    case (AccelerationCapType::Output):
        args.cap.x = 15;
        args.cap_mode = rawaccel::cap_mode::out;
        break;
    case (AccelerationCapType::Both):
        args.cap_mode = rawaccel::cap_mode::io;
        break;
    }

    std::function<double(double x, const rawaccel::accel_args &args)> rawaccelFunction;
    switch (accelerationFunction) {
    case AccelerationFunction::Linear:
        args.mode = rawaccel::accel_mode::classic;
        args.exponent_classic = 2.0;
        if (gain) {
            rawaccelFunction = rawaccel::classic<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::classic<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::Classic:
        args.mode = rawaccel::accel_mode::classic;
        if (gain) {
            rawaccelFunction = rawaccel::classic<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::classic<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::Jump:
        args.mode = rawaccel::accel_mode::jump;
        if (gain) {
            rawaccelFunction = rawaccel::jump<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::jump<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::Natural:
        args.mode = rawaccel::accel_mode::natural;
        if (gain) {
            rawaccelFunction = rawaccel::natural<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::natural<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::Synchronous:
        args.mode = rawaccel::accel_mode::synchronous;
        if (gain) {
            rawaccelFunction = rawaccel::activation_framework<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::activation_framework<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::Power:
        args.mode = rawaccel::accel_mode::power;
        if (gain) {
            rawaccelFunction = rawaccel::power<rawaccel::GAIN>{args};
        } else {
            rawaccelFunction = rawaccel::power<rawaccel::LEGACY>{args};
        }
        break;
    case AccelerationFunction::LookUpTable: {
        args.mode = rawaccel::accel_mode::lookup;
        constexpr qsizetype maxPoints = std::min(LIBINPUT_ACCEL_NPOINTS_MAX, static_cast<qsizetype>(rawaccel::LUT_RAW_DATA_CAPACITY / 2));
        const qsizetype pointCount = std::min(lookUpTablePoints.length(), maxPoints);
        if (pointCount < 2) {
            rawaccelFunction = rawaccel::accel_noaccel{};
        } else {
            args.gain = true;
            args.length = pointCount * 2;
            for (qsizetype i = 0; i < pointCount; ++i) {
                args.data[i * 2] = i * lookUpTableStepSize + 0.001;
                args.data[i * 2 + 1] = lookUpTablePoints[i];
            }
            rawaccelFunction = rawaccel::lookup{args};
        }
        break;
    }
    case AccelerationFunction::Off:
        args.mode = rawaccel::accel_mode::noaccel;
        rawaccelFunction = rawaccel::accel_noaccel{};
        break;
    }

    const double starter = 1; // Helper.GetSensitivityFactor(settings)

    double lastInputMagnitude = 0;
    double lastOutputMagnitude = 0;

    auto round_to_digits = [](double value, int digits) -> double {
        const double factor = std::pow(10.0, digits);
        return std::round(value * factor) / factor;
    };

    const double max = 64.0;
    const double stepSize = 64.0 / max;
    for (int i = 0; i < 64; ++i) {
        const double inputVelocity = std::lerp(0.0, max, static_cast<double>(i) / 63.0);
        const double outMagnitude = inputVelocity * rawaccelFunction(inputVelocity, args);
        const double inDiff = round_to_digits(inputVelocity - lastInputMagnitude, 5);
        const double outDiff = round_to_digits(outMagnitude - lastOutputMagnitude, 5);
        const double ratio = (inputVelocity > 0.0) ? (outMagnitude / inputVelocity) : (0.0);
        const double slope = (inDiff > 0) ? (outDiff / inDiff) : (starter);

        sensitivityPoints << ratio;
        velocityPoints << outMagnitude;
        gainPoints << slope;
    }

    QVariantMap graphs{};
    graphs.insert(QStringLiteral(u"stepSize"), QVariant::fromValue(1.0));
    graphs.insert(QStringLiteral(u"sensitivity"), QVariant::fromValue(sensitivityPoints));
    graphs.insert(QStringLiteral(u"velocity"), QVariant::fromValue(velocityPoints));
    graphs.insert(QStringLiteral(u"gain"), QVariant::fromValue(gainPoints));
    return graphs;
}

void KWinWaylandBackend::onDeviceAdded(QString sysName)
{
    if (std::ranges::any_of(std::as_const(m_devices), [sysName](const std::unique_ptr<KWinWaylandDevice> &device) {
            return device->sysName() == sysName;
        })) {
        return;
    }

    QDBusInterface deviceIface(QStringLiteral("org.kde.KWin"),
                               QStringLiteral("/org/kde/KWin/InputDevice/") + sysName,
                               QStringLiteral("org.kde.KWin.InputDevice"),
                               QDBusConnection::sessionBus(),
                               this);
    QVariant reply = deviceIface.property("pointer");

    if (reply.isValid() && reply.toBool()) {
        reply = deviceIface.property("touchpad");
        if (reply.isValid() && reply.toBool()) {
            return;
        }

        auto dev = std::make_unique<KWinWaylandDevice>(sysName);
        if (!dev->init()) {
            Q_EMIT deviceAdded(false);
            return;
        }

        connect(dev.get(), &KWinWaylandDevice::needsSaveChanged, this, &InputBackend::needsSaveChanged);
        qCDebug(KCM_MOUSE).nospace() << "Device connected: " << dev->name() << " (" << dev->sysName() << ")";
        m_devices.push_back(std::move(dev));
        Q_EMIT deviceAdded(true);
        Q_EMIT inputDevicesChanged();
    }
}

void KWinWaylandBackend::onDeviceRemoved(QString sysName)
{
    const auto it = std::ranges::find_if(std::as_const(m_devices), [sysName](const std::unique_ptr<KWinWaylandDevice> &device) {
        return device->sysName() == sysName;
    });
    if (it == m_devices.cend()) {
        return;
    }
    int index = std::distance(m_devices.cbegin(), it);

    // delete at the end of the function, after change signals have been fired
    std::unique_ptr<KWinWaylandDevice> dev = std::move(m_devices[index]);
    m_devices.erase(m_devices.cbegin() + index);

    bool deviceNeededSave = dev->isSaveNeeded();
    disconnect(dev.get(), nullptr, this, nullptr);

    qCDebug(KCM_MOUSE).nospace() << "Device disconnected: " << dev->name() << " (" << dev->sysName() << ")";

    Q_EMIT deviceRemoved(index);
    Q_EMIT inputDevicesChanged();

    if (deviceNeededSave) {
        Q_EMIT needsSaveChanged();
    }
}

QList<InputDevice *> KWinWaylandBackend::inputDevices() const
{
    QList<InputDevice *> devices;
    devices.reserve(m_devices.size());
    for (const auto &device : m_devices) {
        devices.append(device.get());
    }
    return devices;
}

int KWinWaylandBackend::deviceCount() const
{
    return m_devices.size();
}

QString KWinWaylandBackend::errorString() const
{
    return m_errorString;
}

#include "moc_kwin_wl_backend.cpp"
