/*
 *  SPDX-FileCopyrightText: 2025 Nicolas Fella <nicolas.fella@gmx.de>
 *
 *  SPDX-License-Identifier: GPL-2.0-or-later
 */

#include "audioinfo.h"

#include <QDebug>

AudioInfo::AudioInfo()
    : QObject()
{
}

QString AudioInfo::appId() const
{
    return m_appId;
}

void AudioInfo::setAppId(const QString &appId)
{
    qWarning() << "appid" << appId;
    m_appId = appId;

    Q_EMIT appIdChanged();
}

QString AudioInfo::appName() const
{
    return m_appName;
}

void AudioInfo::setAppName(const QString &appName)
{
    qWarning() << "appname" << appName;
    m_appName = appName;

    Q_EMIT appNameChanged();
}

int AudioInfo::pid() const
{
    return m_pid;
}

void AudioInfo::setPid(int pid)
{
    qWarning() << "pid" << pid;
    m_pid = pid;
    Q_EMIT pidChanged();
}

bool AudioInfo::hasAudioStream() const
{
    return false;
}

bool AudioInfo::playingAudio() const
{
    return false;
}

// bool AudioInfo::muted() const
// {
//     return false;
// }

void AudioInfo::toggleMuted()
{
}
