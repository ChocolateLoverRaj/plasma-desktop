/*
    SPDX-FileCopyrightText: 2024 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "overflowmodel.h"
#include "positioner.h"

OverflowModel::OverflowModel(QObject *parent)
    : QAbstractListModel(parent)
{
    connect(this, &OverflowModel::modelReset, this, &OverflowModel::countChanged);
    connect(this, &OverflowModel::rowsInserted, this, &OverflowModel::countChanged);
    connect(this, &OverflowModel::rowsRemoved, this, &OverflowModel::countChanged);
}

Positioner *OverflowModel::positioner() const
{
    return m_positioner;
}

void OverflowModel::setPositioner(Positioner *positioner)
{
    if (m_positioner == positioner) {
        return;
    }

    beginResetModel();

    if (m_positioner) {
        disconnectPositioner();
    }

    m_positioner = positioner;

    if (m_positioner) {
        connectPositioner();
    }

    endResetModel();
    Q_EMIT positionerChanged();
}

int OverflowModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid() || !m_positioner) {
        return 0;
    }
    return m_positioner->overflowCount();
}

QVariant OverflowModel::data(const QModelIndex &index, int role) const
{
    if (!m_positioner || !index.isValid()) {
        return {};
    }
    return m_positioner->overflowData(index.row(), role);
}

QHash<int, QByteArray> OverflowModel::roleNames() const
{
    if (m_positioner) {
        return m_positioner->roleNames();
    }
    return QAbstractListModel::roleNames();
}

int OverflowModel::overflowSourceRow(int overflowIndex) const
{
    if (!m_positioner) {
        return -1;
    }
    return m_positioner->overflowSourceRow(overflowIndex);
}

void OverflowModel::connectPositioner()
{
    auto resetSelf = [this]() {
        beginResetModel();
        endResetModel();
    };
    connect(m_positioner, &Positioner::modelReset, this, resetSelf);
    connect(m_positioner, &Positioner::layoutChanged, this, resetSelf);
    connect(m_positioner, &Positioner::rowsInserted, this, resetSelf);
    connect(m_positioner, &Positioner::rowsRemoved, this, resetSelf);
    connect(m_positioner, &Positioner::maxVisibleChanged, this, resetSelf);
    connect(m_positioner, &Positioner::dataChanged, this, &OverflowModel::onPositionerDataChanged);
}

void OverflowModel::disconnectPositioner()
{
    disconnect(m_positioner, nullptr, this, nullptr);
}

void OverflowModel::onPositionerDataChanged(const QModelIndex &topLeft, const QModelIndex &bottomRight, const QList<int> &roles)
{
    if (!m_positioner || m_positioner->maxVisible() <= 0) {
        return;
    }

    const int overflowCount = m_positioner->overflowCount();
    if (overflowCount <= 0) {
        return;
    }

    Q_EMIT dataChanged(createIndex(0, 0), createIndex(overflowCount - 1, 0), roles);
}
