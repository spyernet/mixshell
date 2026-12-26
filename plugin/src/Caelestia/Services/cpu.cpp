#include "cpu.hpp"

#include <qfile.h>
#include <qregularexpression.h>

#include <cmath>
#include <cstdlib>

#include "sensorslib.hpp"

namespace caelestia::shell::services {

using Qt::StringLiterals::operator""_s;

Cpu::Cpu(QObject* parent)
    : TickingService(parent) {
    readNameOnce();
}

QString Cpu::name() const {
    return m_name;
}

qreal Cpu::percentage() const {
    return m_percentage;
}

qreal Cpu::temperature() const {
    return m_temperature;
}

void Cpu::tick() {
    if (!m_nameLoaded) {
        readNameOnce();
    }
    refreshPercentage();
    refreshTemperature();
}

void Cpu::readNameOnce() {
    QFile f(u"/proc/cpuinfo"_s);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    QByteArray line;
    while (!(line = f.readLine()).isEmpty()) {
        if (!line.startsWith("model name")) {
            continue;
        }
        const qsizetype colon = line.indexOf(':');
        if (colon < 0) {
            continue;
        }
        const QString cleaned = cleanName(QString::fromLatin1(line.constData() + colon + 1).trimmed());
        m_nameLoaded = true;
        if (cleaned == m_name) {
            return;
        }
        m_name = cleaned;
        emit nameChanged();
        return;
    }
}

void Cpu::refreshPercentage() {
    QFile f(u"/proc/stat"_s);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    const QByteArray line = f.readLine();
    if (!line.startsWith("cpu ")) {
        return;
    }

    const char* p = line.constData() + 4;
    quint64 total = 0;
    quint64 idle = 0;
    for (int i = 0; i < 7; ++i) {
        char* end = nullptr;
        const quint64 v = std::strtoull(p, &end, 10);
        if (end == p) {
            return;
        }
        total += v;
        if (i == 3 || i == 4) {
            idle += v;
        }
        p = end;
    }

    const quint64 totalDiff = total > m_lastTotal ? total - m_lastTotal : 0;
    const quint64 idleDiff = idle > m_lastIdle ? idle - m_lastIdle : 0;
    const qreal newPerc = totalDiff > 0 ? 1.0 - static_cast<qreal>(idleDiff) / static_cast<qreal>(totalDiff) : 0.0;

    m_lastTotal = total;
    m_lastIdle = idle;

    if (std::abs(newPerc - m_percentage) > 0.0001) {
        m_percentage = newPerc;
        emit percentageChanged();
    }
}

void Cpu::refreshTemperature() {
    const auto t = sensorslib::cpuPackageTemp();
    const qreal newTemp = t.value_or(0.0);
    if (std::abs(newTemp - m_temperature) > 0.05) {
        m_temperature = newTemp;
        emit temperatureChanged();
    }
}

QString Cpu::cleanName(QString s) {
    static const QRegularExpression k_noise(
        u"\\(R\\)|\\(TM\\)|CPU|\\d+(?:th|nd|rd|st) Gen |Core |Processor"_s, QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression k_spaces(u"\\s+"_s);

    s.replace(k_noise, {});
    s.replace(k_spaces, u" "_s);
    return s.trimmed();
}

} // namespace caelestia::shell::services
