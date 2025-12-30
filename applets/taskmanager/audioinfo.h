/*
 *  SPDX-FileCopyrightText: 2025 Nicolas Fella <nicolas.fella@gmx.de>
 *
 *  SPDX-License-Identifier: GPL-2.0-or-later
 */

#pragma once

#include "qqmlregistration.h"
#include <QObject>

class AudioInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    // input
    Q_PROPERTY(QString appId READ appId WRITE setAppId NOTIFY appIdChanged FINAL)
    Q_PROPERTY(int pid READ pid WRITE setPid NOTIFY pidChanged FINAL)
    Q_PROPERTY(QString appName READ appName WRITE setAppName NOTIFY appNameChanged FINAL)

    // output
    Q_PROPERTY(bool hasAudioStream READ hasAudioStream NOTIFY hasAudioStreamChanged FINAL)
    Q_PROPERTY(bool playingAudio READ playingAudio NOTIFY playingAudioChanged FINAL)
    // Q_PROPERTY(bool muted READ muted NOTIFY mutedChanged FINAL)
public:
    AudioInfo();

    QString appId() const;
    void setAppId(const QString &appId);
    Q_SIGNAL void appIdChanged();

    QString appName() const;
    void setAppName(const QString &appName);
    Q_SIGNAL void appNameChanged();

    int pid() const;
    void setPid(int pid);
    Q_SIGNAL void pidChanged();

    bool hasAudioStream() const;
    Q_SIGNAL void hasAudioStreamChanged();

    bool playingAudio() const;
    Q_SIGNAL void playingAudioChanged();

    // bool muted() const;
    // Q_SIGNAL void mutedChanged();

    Q_INVOKABLE void toggleMuted();

private:
    QString m_appId;
    QString m_appName;
    int m_pid;
};
