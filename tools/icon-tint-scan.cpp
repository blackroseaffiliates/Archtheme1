#include <QDirIterator>
#include <QGuiApplication>
#include <QIcon>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSet>
#include <QSettings>
#include <QStandardPaths>
#include <array>
#include <cmath>
#include <iostream>

// Determine a dark tile color from visible, chromatic pixels of the installed artwork.
static QColor tileTint(const QImage &image) {
    struct Bin { double r=0,g=0,b=0,w=0; };
    std::array<Bin,12> bins{};
    double visible=0;
    for (int y=0;y<image.height();y++) for (int x=0;x<image.width();x++) {
        const auto p=image.pixelColor(x,y);
        const auto alpha=p.alphaF();
        if (alpha<.45) continue;
        visible+=alpha;
        const double r=p.redF(), g=p.greenF(), b=p.blueF();
        const auto high=std::max({r,g,b}), chroma=high-std::min({r,g,b});
        if(high<.17 || chroma<.12) continue;
        const auto hue=high==r?(g-b)/chroma:high==g?2+(b-r)/chroma:4+(r-g)/chroma;
        auto &bin=bins[(static_cast<int>(std::lround(hue*2))+12)%12];
        const auto weight=alpha*(.25+chroma)*(.55+high*.45);
        bin.r+=r*weight; bin.g+=g*weight; bin.b+=b*weight; bin.w+=weight;
    }
    Bin peak;
    for (int i=0;i<12;i++) {
        auto sum=bins[i];
        for (int n : {(i+11)%12,(i+1)%12}) {
            sum.r+=bins[n].r*.4; sum.g+=bins[n].g*.4; sum.b+=bins[n].b*.4; sum.w+=bins[n].w*.4;
        }
        if(sum.w>peak.w) peak=sum;
    }
    if(peak.w<std::max(1.2,visible*.035)) return QColor("#41464d");
    const double scale=.46/std::max({peak.r,peak.g,peak.b});
    return QColor::fromRgbF(.055+peak.r*scale,.055+peak.g*scale,.055+peak.b*scale);
}

int main(int argc,char **argv) {
    QGuiApplication app(argc,argv);
    QIcon::setThemeName(QStringLiteral("Archtheme1-Glass"));
    QIcon::setFallbackThemeName(QStringLiteral("hicolor"));
    QJsonObject palette;
    QSet<QString> seen;
    for (const auto &base : QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation)) {
        QDirIterator files(base,QStringList{"*.desktop"},QDir::Files,QDirIterator::Subdirectories);
        while(files.hasNext()) {
            const auto path=files.next();
            auto id=QDir(base).relativeFilePath(path).toLower().replace('/','-');
            if (!id.endsWith(".desktop")) continue;
            id.chop(8);
            if(seen.contains(id)) continue;
            seen.insert(id);
            QSettings item(path,QSettings::IniFormat);
            item.beginGroup("Desktop Entry");
            if(item.value("Hidden").toBool() || item.value("NoDisplay").toBool() ||
               item.value("Type","Application").toString()!="Application") continue;
            const auto source=item.value("Icon").toString();
            if(source.isEmpty()) continue;
            const auto icon=source.startsWith('/')?QIcon(source):QIcon::fromTheme(source);
            const auto image=icon.pixmap(QSize(32,32)).toImage();
            if(!image.isNull()) palette.insert(id,tileTint(image).name());
        }
    }
    std::cout << QJsonDocument(palette).toJson(QJsonDocument::Indented).constData();
}
