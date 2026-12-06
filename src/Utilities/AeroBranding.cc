#include "AeroBranding.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QRegularExpression>
#include <QtGui/QGuiApplication>

namespace AeroBranding {

QString rebrand(const QString &text)
{
    if (!text.contains(QLatin1String("QGroundControl")) && !text.contains(QLatin1String("QGC"))) {
        return text;
    }
    const QString name = QGuiApplication::applicationDisplayName();
    if (name.isEmpty()) {
        return text;
    }

    QString result = text;
    result.replace(QLatin1String("QGroundControl Daily"), name);
    result.replace(QLatin1String("QGroundControl"), name);
    // Whole word only: keeps identifiers such as QGC_FOO or file names like *.qgc untouched
    static const QRegularExpression qgcWord(QStringLiteral("(?<![A-Za-z0-9_.])QGC(?![A-Za-z0-9_])"));
    result.replace(qgcWord, name);
    return result;
}

} // namespace AeroBranding

AeroBrandTranslator::AeroBrandTranslator(QObject *parent)
    : QTranslator(parent)
{
}

void AeroBrandTranslator::setSources(const QList<QTranslator *> &sources)
{
    _sources.clear();
    for (QTranslator *const source : sources) {
        if (source) {
            _sources.append(source);
        }
    }
}

QString AeroBrandTranslator::translate(const char *context, const char *sourceText, const char *disambiguation,
                                       int n) const
{
    for (const QPointer<QTranslator> &source : _sources) {
        if (!source) {
            continue;
        }
        const QString translated = source->translate(context, sourceText, disambiguation, n);
        if (!translated.isEmpty()) {
            return AeroBranding::rebrand(translated);
        }
    }

    // Untranslated: only answer when the source text names the upstream product
    const QString source = QString::fromUtf8(sourceText);
    const QString rebranded = AeroBranding::rebrand(source);
    return (rebranded == source) ? QString() : rebranded;
}
