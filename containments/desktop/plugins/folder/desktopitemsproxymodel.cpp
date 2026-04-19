/*
    SPDX-FileCopyrightText: 2026 Ramil Nurmanov <ramil2004nur@gmail.com>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

#include "desktopitemsproxymodel.h"
#include "foldermodel.h"
#include "positioner.h"

DesktopItemsProxyModel::DesktopItemsProxyModel(QObject *parent)
    : QSortFilterProxyModel(parent)
{
    setDynamicSortFilter(true);
}

void DesktopItemsProxyModel::setSourceModel(QAbstractItemModel *sourceModel)
{
    if (this->sourceModel() == sourceModel) {
        return;
    }

    disconnectSourceModelSignals(this->sourceModel());
    QSortFilterProxyModel::setSourceModel(sourceModel);
    connectSourceModelSignals(sourceModel);
    invalidateFilter();
}

Positioner::ViewMode DesktopItemsProxyModel::viewMode() const
{
    return m_viewMode;
}

void DesktopItemsProxyModel::setViewMode(Positioner::ViewMode mode)
{
    if (m_viewMode == mode) {
        return;
    }

    m_viewMode = mode;
    Q_EMIT viewModeChanged();
    invalidateFilter();
}

int DesktopItemsProxyModel::maxVisible() const
{
    return m_maxVisible;
}

void DesktopItemsProxyModel::setMaxVisible(int maxVisible)
{
    if (m_maxVisible == maxVisible) {
        return;
    }

    m_maxVisible = maxVisible;
    Q_EMIT maxVisibleChanged();
    invalidateFilter();
}

void DesktopItemsProxyModel::refresh()
{
    invalidateFilter();
}

int DesktopItemsProxyModel::sourceRowForProxyRow(int proxyRow) const
{
    if (proxyRow < 0 || proxyRow >= rowCount()) {
        return -1;
    }

    const QModelIndex proxyIdx = index(proxyRow, 0);
    if (!proxyIdx.isValid()) {
        return -1;
    }

    const QModelIndex srcIdx = mapToSource(proxyIdx);
    return srcIdx.isValid() ? srcIdx.row() : -1;
}

int DesktopItemsProxyModel::proxyRowForSourceRow(int sourceRow) const
{
    if (sourceRow < 0 || !sourceModel()) {
        return -1;
    }

    const QModelIndex srcIdx = sourceModel()->index(sourceRow, 0);
    if (!srcIdx.isValid()) {
        return -1;
    }

    const QModelIndex proxyIdx = mapFromSource(srcIdx);
    return proxyIdx.isValid() ? proxyIdx.row() : -1;
}

int DesktopItemsProxyModel::folderRowForProxyRow(int proxyRow) const
{
    const int sourceRow = sourceRowForProxyRow(proxyRow);
    if (sourceRow < 0) {
        return -1;
    }

    const auto *positioner = qobject_cast<const Positioner *>(sourceModel());

    if (positioner && positioner->folderModel()) {
        const QModelIndex srcIdx = sourceModel()->index(sourceRow, 0);
        const QUrl url = sourceModel()->data(srcIdx, FolderModel::UrlRole).toUrl();
        const int stableFolderRow = positioner->folderModel()->indexForUrl(url);
        if (stableFolderRow >= 0) {
            return stableFolderRow;
        }
    }

    return positioner ? positioner->map(sourceRow) : sourceRow;
}

QUrl DesktopItemsProxyModel::urlForProxyRow(int proxyRow) const
{
    const int sourceRow = sourceRowForProxyRow(proxyRow);
    if (sourceRow < 0 || !sourceModel()) {
        return QUrl();
    }

    const QModelIndex srcIdx = sourceModel()->index(sourceRow, 0);
    if (!srcIdx.isValid()) {
        return QUrl();
    }

    const QVariant value = sourceModel()->data(srcIdx, FolderModel::UrlRole);
    const QUrl url = value.toUrl();
    if (url.isValid() && !url.isEmpty()) {
        return url;
    }

    return QUrl(value.toString());
}

bool DesktopItemsProxyModel::filterAcceptsRow(int sourceRow, const QModelIndex &sourceParent) const
{
    Q_UNUSED(sourceParent)

    const bool isDesktop = (m_viewMode == Positioner::DesktopView);
    const bool isOverflowDialog = (m_viewMode == Positioner::OverflowDialogView);
    const int visibleCutoff = m_maxVisible > 0 ? m_maxVisible : 0;

    bool accept = true;

    if (isDesktop) {
        accept = (sourceRow < visibleCutoff);
    } else if (isOverflowDialog) {
        accept = (sourceRow >= visibleCutoff);
        if (accept) {
            const auto *positioner = qobject_cast<const Positioner *>(sourceModel());
            if (positioner) {
                accept = !positioner->isBlank(sourceRow);
            }
        }
    }

    return accept;
}

void DesktopItemsProxyModel::connectSourceModelSignals(QAbstractItemModel *model)
{
    if (!model) {
        return;
    }
    connect(model, &QAbstractItemModel::rowsInserted, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    connect(model, &QAbstractItemModel::rowsRemoved, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    connect(model, &QAbstractItemModel::rowsMoved, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    connect(model, &QAbstractItemModel::layoutChanged, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    connect(model, &QAbstractItemModel::modelReset, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    if (auto *positioner = qobject_cast<Positioner *>(model)) {
        connect(positioner, &Positioner::compacted, this, &DesktopItemsProxyModel::refresh, Qt::UniqueConnection);
    }
}

void DesktopItemsProxyModel::disconnectSourceModelSignals(QAbstractItemModel *model)
{
    if (!model) {
        return;
    }
    disconnect(model, &QAbstractItemModel::rowsInserted, this, &DesktopItemsProxyModel::refresh);
    disconnect(model, &QAbstractItemModel::rowsRemoved, this, &DesktopItemsProxyModel::refresh);
    disconnect(model, &QAbstractItemModel::rowsMoved, this, &DesktopItemsProxyModel::refresh);
    disconnect(model, &QAbstractItemModel::layoutChanged, this, &DesktopItemsProxyModel::refresh);
    disconnect(model, &QAbstractItemModel::modelReset, this, &DesktopItemsProxyModel::refresh);
    if (auto *positioner = qobject_cast<Positioner *>(model)) {
        disconnect(positioner, &Positioner::compacted, this, &DesktopItemsProxyModel::refresh);
    }
}