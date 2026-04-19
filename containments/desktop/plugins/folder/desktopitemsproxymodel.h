/*
    SPDX-FileCopyrightText: 2026 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

#pragma once

#include <QSortFilterProxyModel>
#include <QUrl>
#include <qqmlregistration.h>

#include "positioner.h"

class DesktopItemsProxyModel : public QSortFilterProxyModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Positioner::ViewMode viewMode READ viewMode WRITE setViewMode NOTIFY viewModeChanged)
    Q_PROPERTY(int maxVisible READ maxVisible WRITE setMaxVisible NOTIFY maxVisibleChanged)

public:
    explicit DesktopItemsProxyModel(QObject *parent = nullptr);

    Positioner::ViewMode viewMode() const;
    void setViewMode(Positioner::ViewMode mode);

    int maxVisible() const;
    void setMaxVisible(int maxVisible);

    Q_INVOKABLE int sourceRowForProxyRow(int proxyRow) const;
    Q_INVOKABLE int proxyRowForSourceRow(int sourceRow) const;
    Q_INVOKABLE int folderRowForProxyRow(int proxyRow) const;
    Q_INVOKABLE QUrl urlForProxyRow(int proxyRow) const;
    Q_INVOKABLE void refresh();

Q_SIGNALS:
    void viewModeChanged();
    void maxVisibleChanged();

protected:
    void setSourceModel(QAbstractItemModel *sourceModel) override;
    bool filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const override;

private:
    void connectSourceModelSignals(QAbstractItemModel *model);
    void disconnectSourceModelSignals(QAbstractItemModel *model);

    Positioner::ViewMode m_viewMode = Positioner::DesktopView;
    int m_maxVisible = -1;
};
