/*
    SPDX-FileCopyrightText: 2018 Roman Gilg <subdiff@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include "inputbackend.h"
#include "kwin_wl_device.h"

#include <KConfigGroup>

#include <memory>
#include <vector>

class QDBusInterface;

class KWinWaylandBackend : public InputBackend
{
    Q_OBJECT

public:
    enum class AccelerationFunction {
        Linear,
        Classic,
        Jump,
        Natural,
        Synchronous,
        Power,
        LookUpTable,
        Off,
    };
    Q_ENUM(AccelerationFunction)
    enum class AccelerationCapType {
        Input,
        Output,
        Both,
    };
    Q_ENUM(AccelerationCapType)

    explicit KWinWaylandBackend();
    ~KWinWaylandBackend();

    bool save() override;
    bool load() override;
    bool defaults() override;
    bool isSaveNeeded() const override;
    QString errorString() const override;
    int deviceCount() const override;
    QList<InputDevice *> inputDevices() const override;

    QVariantMap buttonMapping() const override;
    void setButtonMapping(const QVariantMap &mapping) override;

    Q_INVOKABLE QVariantMap computeAccelerationGraphs(const AccelerationFunction accelerationFunction,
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
                                                      const double lookUpTableStepSize);

private Q_SLOTS:
    void onDeviceAdded(QString);
    void onDeviceRemoved(QString);

private:
    void findDevices();
    // all_of without short-circuiting is like for_each but with an AND-reduced accumulator.
    bool forAllDevices(bool (KWinWaylandDevice::*f)()) const;

    static KConfigGroup mouseButtonRebindsConfigGroup();

    std::unique_ptr<QDBusInterface> m_deviceManager;
    std::vector<std::unique_ptr<KWinWaylandDevice>> m_devices;
    QVariantMap m_buttonMapping;
    QVariantMap m_loadedButtonMapping;

    QString m_errorString;
};
