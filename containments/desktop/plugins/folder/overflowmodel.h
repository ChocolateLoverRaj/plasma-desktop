/*
    SPDX-FileCopyrightText: 2024 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include "positioner.h"

#include <QAbstractListModel>
#include <qqmlregistration.h>

class OverflowModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Positioner *positioner READ positioner WRITE setPositioner NOTIFY positionerChanged)
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

public:
    explicit OverflowModel(QObject *parent = nullptr);

    Positioner *positioner() const;
    void setPositioner(Positioner *positioner);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    Q_INVOKABLE int overflowSourceRow(int overflowIndex) const;

Q_SIGNALS:
    void positionerChanged();
    void countChanged();

private:
    void connectPositioner();
    void disconnectPositioner();
    void onPositionerDataChanged(const QModelIndex &topLeft, const QModelIndex &bottomRight, const QList<int> &roles);

    Positioner *m_positioner = nullptr;
};
