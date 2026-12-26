#include "memory.hpp"

#include <qfile.h>

#include <cstdlib>

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

Memory::Memory(QObject* parent)
    : TickingService(parent) {}

qreal Memory::used() const {
    return m_used;
}

qreal Memory::total() const {
    return m_total;
}

qreal Memory::percentage() const {
    return m_total > 0.0 ? m_used / m_total : 0.0;
}

void Memory::tick() {
    QFile f(u"/proc/meminfo"_s);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    bool hasTotal = false;
    bool hasAvail = false;
    quint64 totalKib = 0;
    quint64 availKib = 0;

    QByteArray line;
    while (!(line = f.readLine()).isEmpty()) {
        if (!hasTotal && line.startsWith("MemTotal:")) {
            totalKib = std::strtoull(line.constData() + 9, nullptr, 10);
            hasTotal = true;
        } else if (!hasAvail && line.startsWith("MemAvailable:")) {
            availKib = std::strtoull(line.constData() + 13, nullptr, 10);
            hasAvail = true;
        }
        if (hasTotal && hasAvail) {
            break;
        }
    }

    if (!hasTotal || !hasAvail || totalKib == 0) {
        return;
    }

    const quint64 usedKib = totalKib > availKib ? totalKib - availKib : 0;

    if (totalKib == m_lastTotal && usedKib == m_lastUsed) {
        return;
    }
    m_lastTotal = totalKib;
    m_lastUsed = usedKib;
    m_total = static_cast<qreal>(totalKib);
    m_used = static_cast<qreal>(usedKib);
    emit changed();
}

} // namespace caelestia::shell::services
