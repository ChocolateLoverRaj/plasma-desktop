/*
    SPDX-FileCopyrightText: 2014 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#pragma once

#include <Plasma/Applet>
#include <QAbstractItemModel>
#include <qqmlregistration.h>

class FolderModel;

class QTimer;

class Positioner : public QAbstractItemModel
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(Plasma::Applet *applet READ applet WRITE setApplet NOTIFY appletChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(FolderModel *folderModel READ folderModel WRITE setFolderModel NOTIFY folderModelChanged)
    Q_PROPERTY(int perStripe READ perStripe WRITE setPerStripe NOTIFY perStripeChanged)
    Q_PROPERTY(int optimalStripes MEMBER m_optimalStripes)
    Q_PROPERTY(int maxVisible READ maxVisible WRITE setMaxVisible NOTIFY maxVisibleChanged)
    Q_PROPERTY(int overflowCount READ overflowCount NOTIFY overflowCountChanged)

    struct PositionsHeader {
        int numStripes;
        int perStripe;
    };

    struct GridPosition {
        bool operator==(const GridPosition &other) const = default;

        int stripe;
        int pos;
    };

    struct ChangedPosition {
        QSet<QString> visitedResolutions;
        GridPosition gridPosition;
    };

public:
    explicit Positioner(QObject *parent = nullptr);
    ~Positioner() override;

    bool enabled() const;
    void setEnabled(bool enabled);

    FolderModel *folderModel() const;
    void setFolderModel(QObject *folderModel);

    int perStripe() const;
    void setPerStripe(int perStripe);

    QStringList positions() const;

    Q_INVOKABLE int map(int row) const;

    Q_INVOKABLE int nearestItem(int currentIndex, Qt::ArrowType direction);

    Q_INVOKABLE bool isBlank(int row) const;
    Q_INVOKABLE int indexForUrl(const QUrl &url) const;

    Q_INVOKABLE void setRangeSelected(int anchor, int to);

    Q_INVOKABLE void reset();

    /**
     * Performs the move operation in the underlying model.
     *
     * @param moves List of indexes that were moved. Two
     *              consecutive entries correspond to the
     *              from and to position.
     *
     * @return The lowest index that was moved. Used to
     *         determine the first selected item.
     */
    Q_INVOKABLE int move(const QVariantList &moves, bool save = true);

    int maxVisible() const;
    void setMaxVisible(int maxVisible);

    int realCount() const;
    
    Q_INVOKABLE QVariant overflowData(int overflowIndex, int role) const;
    Q_INVOKABLE int overflowSourceRow(int overflowIndex) const;
    Q_INVOKABLE int overflowCount() const;

    void loadAndApplyPositionsConfig(const QString &resolution = QString());
    void savePositionsConfig();

    QHash<int, QByteArray> roleNames() const override;

    QModelIndex index(int row, int column, const QModelIndex &parent = QModelIndex()) const override;
    QModelIndex parent(const QModelIndex &index) const override;

    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    int columnCount(const QModelIndex &parent = QModelIndex()) const override;

    Plasma::Applet *applet() const;
    void setApplet(Plasma::Applet *applet);

    bool screenInUse() const;

    bool updateResolution();

#ifdef BUILD_TESTING
    QHash<int, int> proxyToSourceMapping() const
    {
        return m_proxyToSource;
    }
    QHash<int, int> sourceToProxyMapping() const
    {
        return m_sourceToProxy;
    }
#endif

Q_SIGNALS:
    void enabledChanged() const;
    void folderModelChanged() const;
    void perStripeChanged() const;
    void appletChanged() const;
    void maxVisibleChanged();
    void overflowCountChanged();

private Q_SLOTS:
    void sourceStatusChanged();
    void sourceDataChanged(const QModelIndex &topLeft, const QModelIndex &bottomRight, const QList<int> &roles);
    void sourceModelAboutToBeReset();
    void sourceModelReset();
    void sourceRowsAboutToBeInserted(const QModelIndex &parent, int start, int end);
    void sourceRowsAboutToBeMoved(const QModelIndex &sourceParent, int sourceStart, int sourceEnd, const QModelIndex &destinationParent, int destinationRow);
    void sourceRowsAboutToBeRemoved(const QModelIndex &parent, int first, int last);
    void sourceLayoutAboutToBeChanged(const QList<QPersistentModelIndex> &parents, QAbstractItemModel::LayoutChangeHint hint);
    void sourceRowsInserted(const QModelIndex &parent, int first, int last);
    void sourceRowsMoved(const QModelIndex &sourceParent, int sourceStart, int sourceEnd, const QModelIndex &destinationParent, int destinationRow);
    void sourceRowsRemoved(const QModelIndex &parent, int first, int last);
    void sourceLayoutChanged(const QList<QPersistentModelIndex> &parents, QAbstractItemModel::LayoutChangeHint hint);
    void onItemAboutToRename(const QString &filename);
    void onItemRenamed(const QString &filename, const QString &newFilename);
    void onListingCompleted();

private:
    void initMaps(int size = -1);
    void updateMaps(int proxyIndex, int sourceIndex);
    int firstRow() const;
    int lastRow() const;
    int firstFreeRow() const;
    void convertFolderModelData();
    void updatePositionsList(int perStripeForPositions = 0);
    void flushPendingChanges(bool inserted);
    void connectSignals(FolderModel *model);
    void disconnectSignals(FolderModel *model);
    bool configurationHasResolution(const QString &resolution) const;
    QString loadConfigData() const;
    void loadChangedPositions();
    QByteArray prepareAndGetChangedPositionsJson();
    QPair<bool, bool> restoreChangedPositions();
    void maybeRestoreAndApplyChangedPositions(bool forceConvertAndSave);

    void ensureOverflowSlot(bool emitReset = true);
    void fillFromOverflow();
    void compactVisible();
    int nthOverflowProxyRow(int n) const;

    bool m_enabled;
    FolderModel *m_folderModel;
    int m_maxVisible = 0;

    int m_perStripe;
    int m_optimalStripes = 0;

    QModelIndexList m_pendingChanges;
    bool m_ignoreNextTransaction;

    std::optional<PositionsHeader> m_positionsHeader;
    QHash<QString, GridPosition> m_positions;
    bool m_deferApplyPositions;
    bool m_deferRestoreChangedPositions = false;
    QVariantList m_deferMovePositions;

    QHash<QString, std::optional<ChangedPosition>> m_changedPositions;

    QHash<int, int> m_proxyToSource;
    QHash<int, int> m_sourceToProxy;
    bool m_beginInsertRowsCalled = false;
    bool m_pendingOverflowReset = false;

    QString m_resolution;

    Plasma::Applet *m_applet = nullptr;

    std::optional<QPair<QString, GridPosition>> m_toRename;

    friend class PositionerTest;
};
