/*
    SPDX-FileCopyrightText: 2014 David Edmundson <kde@davidedmundson.co.uk>
    SPDX-FileCopyrightText: 2014 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "subdialog.h"

#include <QGuiApplication>
#include <QScreen>

SubDialog::SubDialog(QQuickItem *parent)
    : PlasmaQuick::Dialog(parent)
{
}

SubDialog::~SubDialog()
{
}

QPoint SubDialog::popupPosition(QQuickItem *item, const QSize &size)
{
    if (!item || !item->window()) {
        return QPoint(0, 0);
    }

    QPointF itemPos = item->mapToScene(QPointF(0, 0));
    itemPos = item->window()->mapToGlobal(itemPos.toPoint());

    const qreal itemW = item->width();
    const qreal itemH = item->height();
    const QRect avail = availableScreenRectForItem(item);

    const qreal x = qBound(static_cast<qreal>(avail.left()), itemPos.x() + itemW / 2.0 - size.width() / 2.0, static_cast<qreal>(avail.right() - size.width()));
    const qreal spaceAbove = itemPos.y() - avail.top();
    const qreal spaceBelow = avail.bottom() - (itemPos.y() + itemH);
    const qreal y = qBound(static_cast<qreal>(avail.top()),
                           spaceAbove >= spaceBelow ? itemPos.y() - size.height() : itemPos.y() + itemH,
                           static_cast<qreal>(avail.bottom() - size.height()));

    return QPoint(qRound(x), qRound(y));
}

QRect SubDialog::availableScreenRectForItem(QQuickItem *item) const
{
    QScreen *screen = QGuiApplication::primaryScreen();

    const QPoint globalPosition = item->window()->mapToGlobal(item->position().toPoint());

    const QList<QScreen *> screens = QGuiApplication::screens();
    for (QScreen *s : screens) {
        if (s->geometry().contains(globalPosition)) {
            screen = s;
        }
    }

    return screen->availableGeometry();
}

bool SubDialog::allowClosing() const
{
    return m_allowClosing;
}

void SubDialog::setAllowClosing(bool allow)
{
    if (m_allowClosing != allow) {
        m_allowClosing = allow;
        Q_EMIT allowClosingChanged();
    }
}

#include "moc_subdialog.cpp"
