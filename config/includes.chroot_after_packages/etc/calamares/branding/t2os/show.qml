/* Diaporama affiché pendant l'installation de T2OS. */
import QtQuick
import calamares.slideshow 1.0

Presentation {
    id: presentation

    function nextSlide() { presentation.goToNextSlide(); }

    Timer {
        interval: 8000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: nextSlide()
    }

    Slide {
        Image {
            id: logo1
            source: "logo.png"
            width: 160; height: 160
            fillMode: Image.PreserveAspectFit
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top; anchors.topMargin: 30
        }
        Text {
            anchors.top: logo1.bottom; anchors.topMargin: 20
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 18
            text: "<b>Bienvenue dans T2OS</b><br/><br/>L'environnement de lab de l'association TUTODECODE : apprendre les réseaux, Linux et la cybersécurité, hors ligne et sans télémétrie."
        }
    }

    Slide {
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 18
            text: "<b>Les applis TUTODECODE</b><br/><br/>T2DECODE pour les cours et les entraînements, TDC Studio pour écrire des cours .tdc, T2C Phantom pour le réseau pair à pair."
        }
    }

    Slide {
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.pixelSize: 18
            text: "<b>Un vrai lab</b><br/><br/>nmap, Wireshark, tcpdump, bind9, nftables, OpenSSH… et virt-manager pour lancer vos propres machines virtuelles (pfSense, serveurs, clients)."
        }
    }

    function onActivate() { presentation.currentSlide = 0; }
    function onLeave() { }
}
