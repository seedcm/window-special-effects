import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: catalog
    property string effectsDir: ""
    property var effects: []
    property string selectedId: ""

    readonly property var selected: {
        var found = find(selectedId)
        return found ? found : (effects.length ? effects[0] : null)
    }

    function find(id) {
        for (var i = 0; i < effects.length; i++)
            if (effects[i].id === id) return effects[i]
        return null
    }

    function dirFor(id) {
        var e = find(id)
        if (!e) return effectsDir + "/" + id
        return effectsDir + "/" + (e.dir || e.id)
    }

    function reload() { catalogFile.reload() }

    function parse(raw) {
        try {
            var data = JSON.parse(raw)
            var list = (data && data.effects) ? data.effects : []
            if (list.length > 0) effects = list
        } catch (e) {
            console.log("window-effects: bad effects/index.json: " + e)
        }
    }

    FileView {
        id: catalogFile
        path: catalog.effectsDir ? catalog.effectsDir + "/index.json" : ""
        watchChanges: true
        preload: true
        onFileChanged: reload()
        onLoaded: catalog.parse(text())
    }
}
