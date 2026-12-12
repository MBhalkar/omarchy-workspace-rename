import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.mbhalkar.workspace-rename"

  property var workspaceNames: ({})
  property int renamingWorkspaceId: 0
  property bool _skipNextClick: false

  function workspaceById(id) {
    var values = Hyprland.workspaces.values
    for (var i = 0; i < values.length; i++) {
      if (values[i].id === id) return values[i]
    }
    return null
  }

  function workspaceIds() {
    var ids = [1, 2, 3, 4, 5]
    var values = Hyprland.workspaces.values

    for (var i = 0; i < values.length; i++) {
      var id = values[i].id
      if (id > 0 && id <= 10 && ids.indexOf(id) === -1) ids.push(id)
    }

    ids.sort(function(left, right) { return left - right })
    return ids
  }

  function focusWorkspace(id) {
    if (!root.bar) return
    root.bar.run("hyprctl dispatch " + Util.shellQuote("hl.dsp.focus({ workspace = \"" + id + "\" })"))
  }

  function workspaceLabel(id) {
    var customName = workspaceNames[String(id)]
    if (customName) {
      return customName
    }
    return String(id)
  }

  function loadWorkspaceNames() {
    try {
      var text = stateFileView.text()
      if (text === "" || text === null) {
        workspaceNames = {}
        return
      }
      var data = JSON.parse(text)
      workspaceNames = data || {}
    } catch (e) {
      workspaceNames = {}
    }
  }

  function openRenamePopup(wsId) {
    renamingWorkspaceId = wsId
    renameInput.text = workspaceNames[String(wsId)] || ""
    _skipNextClick = true
    renamePopup.open = true
    renameInput.forceActiveFocus()
  }

  function closeRenamePopup() {
    renamePopup.open = false
    renamingWorkspaceId = 0
  }

  // The rename helper ships beside this file, but a standard `omarchy plugin
  // add` installs only the checkout and never puts that script on PATH, so the
  // bare command name resolves nowhere. Resolve it from the QML file's own
  // location instead — the plugin directory is fixed relative to this file —
  // and run it as argv, so the name never reaches a shell to be re-tokenized.
  readonly property string renameScript: {
    var url = String(Qt.resolvedUrl("omarchy-workspace-rename"))
    if (url.indexOf("file://") !== 0) return ""
    var path = url.slice("file://".length)
    // Qt hands back a percent-encoded URL; a path with no escapes decodes to
    // itself, and one containing a literal '%' that is not an escape throws —
    // there the encoded form is already the real path, so keep it rather than
    // abandoning the rename.
    try { return decodeURIComponent(path) } catch (e) { return path }
  }

  function saveWorkspaceName() {
    var wsId = renamingWorkspaceId
    var newName = renameInput.text.trim()

    closeRenamePopup()

    if (wsId <= 0) return
    if (newName === "" || newName.indexOf(" ") !== -1) return
    if (root.renameScript === "") return

    Util.execArgv([root.renameScript, String(wsId), newName])
  }

  readonly property real trailingGap: root.vertical ? 0 : Style.spaceReal(1.5)

  implicitWidth: grid.implicitWidth + trailingGap
  implicitHeight: grid.implicitHeight

  Component.onCompleted: {
    loadWorkspaceNames()
  }

  FileView {
    id: stateFileView
    path: Quickshell.env("HOME") + "/.local/share/omarchy-workspace-rename/workspace-names.json"
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onLoaded: root.loadWorkspaceNames()
    onFileChanged: reload()
  }

  Connections {
    target: Hyprland
    function onFocusedWorkspaceChanged() {
      if (renamePopup.open) closeRenamePopup()
    }
  }

  GridLayout {
    id: grid
    anchors.fill: parent
    anchors.rightMargin: root.trailingGap
    columns: root.vertical ? 1 : root.workspaceIds().length
    columnSpacing: root.vertical ? 0 : Style.space(1)
    rowSpacing: root.vertical ? Style.space(2) : 0

    Repeater {
      model: root.workspaceIds()

      WidgetButton {
        required property int modelData

        readonly property var workspace: root.workspaceById(modelData)
        readonly property bool occupied: workspace !== null && workspace.toplevels.values.length > 0
        readonly property bool focused: Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData

        bar: root.bar
        readonly property string customLabel: root.workspaceLabel(modelData)
        text: customLabel !== "" && customLabel !== null ? customLabel : (focused ? "󰻿" : String(modelData))
        active: focused
        opacity: occupied || focused ? 1 : 0.5
        horizontalMargin: 6
        verticalPadding: 6
        fixedWidth: customLabel !== "" && customLabel !== null ? (root.vertical ? root.barSize : -1) : (root.vertical ? root.barSize : Style.space(20))
        fixedHeight: root.barSize
        onPressed: function(button) {
          if (button === Qt.LeftButton && focused) {
            root.openRenamePopup(modelData)
          } else {
            root.focusWorkspace(modelData)
          }
        }
      }
    }
  }

  MouseArea {
    anchors.fill: parent
    visible: renamePopup.open
    z: 50
    onPressed: function(mouse) {
      if (root._skipNextClick) {
        root._skipNextClick = false
        mouse.accepted = false
        return
      }
      root.closeRenamePopup()
      mouse.accepted = true
    }
  }

  PopupCard {
    id: renamePopup
    anchorItem: root
    bar: root.bar
    open: false
    grabFocus: true
    contentWidth: renameContent.implicitWidth + 32
    contentHeight: renameContent.implicitHeight + 24
    triggerMode: "hover"

    anchor {
      adjustment: PopupAdjustment.Slide
      edges: Edges.Top | Edges.Left
      gravity: Edges.Bottom | Edges.Right
      rect.width: 1
      rect.height: 1

      onAnchoring: {
        if (!root.bar) return
        var popupWidth = renamePopup.contentWidth
        var popupHeight = renamePopup.contentHeight
        var cx = 0
        var cy = 0

        if (root.bar.position === "top" || root.bar.position === "bottom") {
          cx = root.width / 2 - popupWidth / 2
          cy = root.bar.position === "top" ? root.height + 6 : -popupHeight - 6
          cx = Math.max(6, Math.min(cx, root.width - popupWidth - 6))
        } else {
          cx = root.bar.position === "left" ? root.width + 6 : -popupWidth - 6
          cy = root.height / 2 - popupHeight / 2
          cy = Math.max(6, Math.min(cy, root.height - popupHeight - 6))
        }

        popupAnchor.rect.x = Math.round(cx)
        popupAnchor.rect.y = Math.round(cy)
      }
    }

    Column {
      id: renameContent
      anchors.centerIn: parent
      spacing: 6

      Text {
        text: "Rename Workspace " + root.renamingWorkspaceId
        color: Commons.Color.foreground
        font.family: Style.font.family
        font.pixelSize: Style.font.body
        horizontalAlignment: Text.AlignHCenter
        anchors.horizontalCenter: parent.horizontalCenter
      }

      TextField {
        id: renameInput
        width: Style.space(160)
        focus: true
        placeholderText: "Enter name\u2026"
        Keys.onReturnPressed: root.saveWorkspaceName()
        Keys.onEnterPressed: root.saveWorkspaceName()
        Keys.onEscapePressed: root.closeRenamePopup()
      }
    }
  }
}
