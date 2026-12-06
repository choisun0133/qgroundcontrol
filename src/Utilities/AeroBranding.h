#pragma once

#include <QtCore/QList>
#include <QtCore/QPointer>
#include <QtCore/QTranslator>

/// AeroResearch: user-visible text never says "QGroundControl" / "QGC"; it says the
/// product name (QCoreApplication::applicationDisplayName(), per brand).
namespace AeroBranding {
QString rebrand(const QString &text);
}

/// Installed last, so Qt asks it first: returns the wrapped translators' result (or the
/// untranslated source text) with the upstream product name replaced.
class AeroBrandTranslator : public QTranslator
{
    Q_OBJECT

public:
    explicit AeroBrandTranslator(QObject *parent = nullptr);

    void setSources(const QList<QTranslator *> &sources);

    QString translate(const char *context, const char *sourceText, const char *disambiguation = nullptr,
                      int n = -1) const override;
    bool isEmpty() const override { return false; }

private:
    QList<QPointer<QTranslator>> _sources;
};
