import QtQuick 2.6
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.KeepAlive 1.2
import QtFeedback 5.0

Page {
    id: page
    allowedOrientations: Orientation.All

    // Persistent state storage
    ConfigurationValue {
        id: confModule
        key: "/apps/harbour-captains-bible/selectedModule"
        defaultValue: ""
    }
    ConfigurationValue {
        id: confBookId
        key: "/apps/harbour-captains-bible/selectedBookId"
        defaultValue: "Gen"
        onValueChanged: page.syncFromExternalConfig()
    }
    ConfigurationValue {
        id: confBookName
        key: "/apps/harbour-captains-bible/selectedBookName"
        defaultValue: "Genesis"
    }
    ConfigurationValue {
        id: confChapter
        key: "/apps/harbour-captains-bible/selectedChapter"
        defaultValue: 1
        onValueChanged: page.syncFromExternalConfig()
    }

    // Persistent bookmarks storage
    ConfigurationValue { id: confBookmarks; key: "/apps/harbour-captains-bible/bookmarks"; defaultValue: "[]" }
    ConfigurationValue {
        id: confTargetVerse
        key: "/apps/harbour-captains-bible/targetVerse"
        defaultValue: 0
        onValueChanged: {
            if (value > 1) {
                page.scrollToVerse(value)
            }
        }
    }

    // Persistent Ribbon Bookmarks (Läsband) storage (0 to 8)
    // Format: "bookId|bookName|chapter"
    ConfigurationValue { id: confRibbonCount; key: "/apps/harbour-captains-bible/ribbonCount"; defaultValue: 3 }
    ConfigurationValue { id: confRibbon1; key: "/apps/harbour-captains-bible/ribbon1"; defaultValue: "" }
    ConfigurationValue { id: confRibbon2; key: "/apps/harbour-captains-bible/ribbon2"; defaultValue: "" }
    ConfigurationValue { id: confRibbon3; key: "/apps/harbour-captains-bible/ribbon3"; defaultValue: "" }
    ConfigurationValue { id: confRibbon4; key: "/apps/harbour-captains-bible/ribbon4"; defaultValue: "" }
    ConfigurationValue { id: confRibbon5; key: "/apps/harbour-captains-bible/ribbon5"; defaultValue: "" }
    ConfigurationValue { id: confRibbon6; key: "/apps/harbour-captains-bible/ribbon6"; defaultValue: "" }
    ConfigurationValue { id: confRibbon7; key: "/apps/harbour-captains-bible/ribbon7"; defaultValue: "" }
    ConfigurationValue { id: confRibbon8; key: "/apps/harbour-captains-bible/ribbon8"; defaultValue: "" }

    // Clipboard formatting settings
    ConfigurationValue { id: confCopyPlacement; key: "/apps/harbour-captains-bible/copyPlacement"; defaultValue: 0 }
    ConfigurationValue { id: confShowVerseNums; key: "/apps/harbour-captains-bible/showVerseNums"; defaultValue: true }
    ConfigurationValue { id: confDelimiter; key: "/apps/harbour-captains-bible/refDelimiter"; defaultValue: ":" }
    ConfigurationValue { id: confRangeDash; key: "/apps/harbour-captains-bible/refRangeDash"; defaultValue: "–" }
    ConfigurationValue { id: confUseShortBookNames; key: "/apps/harbour-captains-bible/useShortBookNames"; defaultValue: false }

    // Screen keep-alive setting
    ConfigurationValue {
        id: confKeepScreenOn
        key: "/apps/harbour-captains-bible/keepScreenOn"
        defaultValue: false
    }

    DisplayBlanking {
        preventBlanking: confKeepScreenOn.value && page.status === PageStatus.Active
    }

    HapticsEffect {
        id: buttonClickHaptic
        attackIntensity: 0.0
        attackTime: 0
        intensity: 1.0
        duration: 50
        fadeIntensity: 0.0
        fadeTime: 0
    }

    property string selectedModule: confModule.value
    property string selectedBookId: confBookId.value
    property string selectedBookName: confBookName.value
    property int selectedChapter: confChapter.value

    // Multi-verse selection state
    property bool selectionMode: false
    property var selectedVerses: []

    onSelectionModeChanged: {
        console.log("[DEBUG] selectionMode changed ->", selectionMode)
    }

    property var biblesList: []

    // Array holding the 3 visual slot datasets: slot 0, slot 1, slot 2
    property var bufferSlots: [
        { bookId: "", bookName: "", chapter: 0, verses: [] },
        { bookId: "", bookName: "", chapter: 0, verses: [] },
        { bookId: "", bookName: "", chapter: 0, verses: [] }
    ]

    // Color palette for up to 8 ribbons
    property var ribbonColors: [
        "#E63946", "#457B9D", "#2A9D8F", "#E9C46A",
        "#F4A261", "#9C27B0", "#00BCD4", "#E91E63"
    ]

    property var ribbonConfs: [
        confRibbon1, confRibbon2, confRibbon3, confRibbon4,
        confRibbon5, confRibbon6, confRibbon7, confRibbon8
    ]

    // Ribbon Helpers: Active highlight & dynamic model generation
    function isRibbonActive(confRibbon) {
        if (!confRibbon || !confRibbon.value || confRibbon.value === "") return false
        var parts = confRibbon.value.split("|")
        if (parts.length >= 3) {
            return (parts[0] === selectedBookId && parseInt(parts[2]) === selectedChapter)
        }
        return false
    }

    function getActiveRibbonsModel() {
        var count = Math.min(Math.max(0, confRibbonCount.value), 8)
        var list = []
        for (var i = 0; i < count; i++) {
            list.push({
                id: i + 1,
                conf: ribbonConfs[i],
                color: ribbonColors[i]
            })
        }
        return list
    }

    property bool isUpdatingBuffer: false
    property int pendingScrollVerse: 0

    onSelectedModuleChanged: confModule.value = selectedModule
    onSelectedBookIdChanged: confBookId.value = selectedBookId
    onSelectedBookNameChanged: confBookName.value = selectedBookName
    onSelectedChapterChanged: confChapter.value = selectedChapter

    // Reacts immediately when CoverPage or BookmarksPage updates dconf keys externally
    function syncFromExternalConfig() {
        if (isUpdatingBuffer) return
        if (confBookId.value !== selectedBookId || confChapter.value !== selectedChapter) {
            selectedBookId = confBookId.value
            selectedBookName = confBookName.value
            selectedChapter = confChapter.value
            initializeBuffer()
            if (confTargetVerse.value > 1) {
                scrollToVerse(confTargetVerse.value)
            }
        }
    }

    function scrollToVerse(verseNum) {
        if (!verseNum || verseNum <= 1) return
        pendingScrollVerse = verseNum
        scrollToVerseTimer.restart()
    }

    Timer {
        id: scrollToVerseTimer
        interval: 120
        repeat: false
        onTriggered: {
            if (page.pendingScrollVerse <= 1) return
            var activeFlickable = slideshow.currentItem
            if (activeFlickable && typeof activeFlickable.scrollToVerseIndex === "function") {
                activeFlickable.scrollToVerseIndex(page.pendingScrollVerse)
            }
            page.pendingScrollVerse = 0
            confTargetVerse.value = 0
        }
    }

    onStatusChanged: {
        if (status === PageStatus.Active) {
            if (confBookId.value !== selectedBookId || confChapter.value !== selectedChapter) {
                selectedBookId = confBookId.value
                selectedBookName = confBookName.value
                selectedChapter = confChapter.value
            }
            bibleManager.refreshModules()
            loadBibles()
            if (confTargetVerse.value > 1) {
                scrollToVerse(confTargetVerse.value)
            }
        }
    }

    // Ribbon Bookmark Helpers
    function saveRibbon(confRibbon) {
        if (!confRibbon) return
        var ribbonVal = selectedBookId + "|" + selectedBookName + "|" + selectedChapter
        confRibbon.value = ribbonVal
        buttonClickHaptic.start()
        console.log("[DEBUG] Ribbon placed:", ribbonVal)
    }

    function jumpToRibbon(confRibbon) {
        if (!confRibbon || confRibbon.value === "") return
        var parts = confRibbon.value.split("|")
        if (parts.length >= 3) {
            selectedBookId = parts[0]
            selectedBookName = parts[1]
            selectedChapter = parseInt(parts[2])
            initializeBuffer()
        }
    }

    // Reliable Top Action Bar for Multi-Selection Mode
    Rectangle {
        id: selectionOverlay
        width: parent.width
        height: Theme.itemSizeMedium + Theme.paddingMedium
        anchors.top: parent.top
        color: Theme.highlightBackgroundColor
        opacity: page.selectionMode ? 0.95 : 0.0
        visible: opacity > 0
        z: 100

        Behavior on opacity {
            FadeAnimation { duration: 200 }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.paddingSmall
            spacing: Theme.paddingSmall

            Button {
                preferredWidth: Math.min(implicitWidth, (selectionOverlay.width - 4 * Theme.paddingSmall) / 3)
                text: qsTr("Cancel")
                onClicked: {
                    page.selectionMode = false
                    page.selectedVerses = []
                }
            }

            Button {
                preferredWidth: Math.min(implicitWidth, (selectionOverlay.width - 4 * Theme.paddingSmall) / 3)
                text: qsTr("Copy (%1)").arg(page.selectedVerses.length)
                enabled: page.selectedVerses.length > 0
                onClicked: {
                    var sorted = page.selectedVerses.slice().sort(function(a, b){ return a - b })
                    var vStart = sorted[0]
                    var vEnd = sorted[sorted.length - 1]

                    var displayBookName = confUseShortBookNames.value
                                           ? bibleManager.getShortBookName(confModule.value, selectedBookId)
                                           : selectedBookName

                    var textToCopy = bibleManager.formatVersesForClipboard(
                        confModule.value,
                        selectedBookId,
                        displayBookName,
                        selectedChapter,
                        vStart,
                        vEnd,
                        confCopyPlacement.value,
                        confShowVerseNums.value,
                        confDelimiter.value,
                        confRangeDash.value
                    )

                    Clipboard.text = textToCopy
                    page.selectionMode = false
                    page.selectedVerses = []
                }
            }

            Button {
                preferredWidth: Math.min(implicitWidth, (selectionOverlay.width - 4 * Theme.paddingSmall) / 3)
                text: qsTr("Create note")
                enabled: page.selectedVerses.length > 0
                onClicked: {
                    var sorted = page.selectedVerses.slice().sort(function(a, b){ return a - b })
                    var vStart = sorted[0]
                    var vEnd = sorted[sorted.length - 1]

                    var displayBookName = confUseShortBookNames.value
                                           ? bibleManager.getShortBookName(confModule.value, selectedBookId)
                                           : selectedBookName

                    var formattedText = bibleManager.formatVersesForClipboard(
                        confModule.value,
                        selectedBookId,
                        displayBookName,
                        selectedChapter,
                        vStart,
                        vEnd,
                        confCopyPlacement.value,
                        confShowVerseNums.value,
                        confDelimiter.value,
                        confRangeDash.value
                    )

                    var sep = confDelimiter.value !== "" ? confDelimiter.value : ":"
                    var dash = confRangeDash.value !== "" ? confRangeDash.value : "–"
                    var refTitle = (vStart === vEnd)
                                   ? (displayBookName + " " + selectedChapter + sep + vStart)
                                   : (displayBookName + " " + selectedChapter + sep + vStart + dash + vEnd)

                    pageStack.push(Qt.resolvedUrl("NoteEditorPage.qml"), {
                        "initialTitle": refTitle,
                        "initialBody": formattedText
                    })

                    page.selectionMode = false
                    page.selectedVerses = []
                }
            }
        }
    }

    Component.onCompleted: {
        loadBibles()
        if (confTargetVerse.value > 1) {
            scrollToVerse(confTargetVerse.value)
        }
    }

    function loadBibles() {
        biblesList = bibleManager.getInstalledBibles()
        if (biblesList && biblesList.length > 0) {
            if (selectedModule === "") {
                var firstItem = biblesList[0]
                selectedModule = (typeof firstItem === "object")
                                 ? (firstItem.moduleName || firstItem["moduleName"] || "")
                                 : firstItem
            }
            initializeBuffer()
        }
    }

    function getAdjacentChapterRef(bookId, bookName, chapter, delta) {
        if (!selectedModule || !bookId) return null

        var targetChapter = chapter + delta
        var totalChapters = bibleManager.getChapterCount(selectedModule, bookId)

        if (targetChapter >= 1 && targetChapter <= totalChapters) {
            return { bookId: bookId, bookName: bookName, chapter: targetChapter }
        }

        var books = bibleManager.getBibleBooks(selectedModule)
        for (var i = 0; i < books.length; i++) {
            if (books[i].bookId === bookId) {
                if (delta > 0 && i + 1 < books.length) {
                    return { bookId: books[i + 1].bookId, bookName: books[i + 1].bookName, chapter: 1 }
                } else if (delta < 0 && i - 1 >= 0) {
                    var prevBook = books[i - 1]
                    var prevTotal = bibleManager.getChapterCount(selectedModule, prevBook.bookId)
                    return { bookId: prevBook.bookId, bookName: prevBook.bookName, chapter: prevTotal > 0 ? prevTotal : 1 }
                }
                break
            }
        }
        return null
    }

    function initializeBuffer() {
        if (selectedModule === "" || selectedBookId === "") return

        isUpdatingBuffer = true

        var currVerses = bibleManager.getChapterVerses(selectedModule, selectedBookId, selectedChapter)
        var currData = { bookId: selectedBookId, bookName: selectedBookName, chapter: selectedChapter, verses: currVerses }

        var prevRef = getAdjacentChapterRef(selectedBookId, selectedBookName, selectedChapter, -1)
        var prevData = prevRef ? { bookId: prevRef.bookId, bookName: prevRef.bookName, chapter: prevRef.chapter, verses: bibleManager.getChapterVerses(selectedModule, prevRef.bookId, prevRef.chapter) }
                               : { bookId: "", bookName: "", chapter: 0, verses: [] }

        var nextRef = getAdjacentChapterRef(selectedBookId, selectedBookName, selectedChapter, 1)
        var nextData = nextRef ? { bookId: nextRef.bookId, bookName: nextRef.bookName, chapter: nextRef.chapter, verses: bibleManager.getChapterVerses(selectedModule, nextRef.bookId, nextRef.chapter) }
                               : { bookId: "", bookName: "", chapter: 0, verses: [] }

        bufferSlots = [prevData, currData, nextData]
        slideshow.currentIndex = 1

        isUpdatingBuffer = false
    }

    function updateBufferCircular(direction) {
        if (isUpdatingBuffer) return
        isUpdatingBuffer = true

        var activeSlot = slideshow.currentIndex
        var prevSlot = (activeSlot + 2) % 3
        var nextSlot = (activeSlot + 1) % 3

        var updated = [bufferSlots[0], bufferSlots[1], bufferSlots[2]]

        if (direction > 0) {
            var nextRef = getAdjacentChapterRef(selectedBookId, selectedBookName, selectedChapter, 1)
            var nextData = nextRef ? { bookId: nextRef.bookId, bookName: nextRef.bookName, chapter: nextRef.chapter, verses: bibleManager.getChapterVerses(selectedModule, nextRef.bookId, nextRef.chapter) }
                                   : { bookId: "", bookName: "", chapter: 0, verses: [] }

            updated[nextSlot] = nextData
            bufferSlots = updated
        } else if (direction < 0) {
            var prevRef = getAdjacentChapterRef(selectedBookId, selectedBookName, selectedChapter, -1)
            var prevData = prevRef ? { bookId: prevRef.bookId, bookName: prevRef.bookName, chapter: prevRef.chapter, verses: bibleManager.getChapterVerses(selectedModule, prevRef.bookId, prevRef.chapter) }
                                   : { bookId: "", bookName: "", chapter: 0, verses: [] }

            updated[prevSlot] = prevData
            bufferSlots = updated
        }

        isUpdatingBuffer = false
    }

    function isBookmarked(vData) {
        if (!vData || typeof vData.verse === "undefined") return false
        var list = []
        try { list = JSON.parse(confBookmarks.value) } catch (e) { list = [] }
        for (var i = 0; i < list.length; i++) {
            if (list[i].module === selectedModule &&
                list[i].bookId === selectedBookId &&
                list[i].chapter === selectedChapter &&
                list[i].verse === vData.verse) {
                return true
            }
        }
        return false
    }

    function toggleBookmark(vData) {
        if (!vData || typeof vData.verse === "undefined") return
        var list = []
        try { list = JSON.parse(confBookmarks.value) } catch (e) { list = [] }
        var vNum = vData.verse
        var foundIndex = -1

        for (var i = 0; i < list.length; i++) {
            if (list[i].module === selectedModule &&
                list[i].bookId === selectedBookId &&
                list[i].chapter === selectedChapter &&
                list[i].verse === vNum) {
                foundIndex = i
                break
            }
        }

        if (foundIndex >= 0) {
            list.splice(foundIndex, 1)
        } else {
            list.push({
                "module": selectedModule,
                "bookId": selectedBookId,
                "bookName": selectedBookName,
                "chapter": selectedChapter,
                "verse": vNum,
                "text": vData.text || ""
            })
        }
        confBookmarks.value = JSON.stringify(list)
    }

    function formatStrongLinks(rawText) {
        if (!rawText) return ""

        var formatted = rawText

        formatted = formatted.replace(/<S>([HG]?\d+)<\/S>/gi, function(match, code) {
            return ' <a href="strong://' + code + '" style="text-decoration:none;"><font color="' + Theme.highlightColor + '"><sup>' + code + '</sup></font></a>'
        })

        formatted = formatted.replace(/<w\s+S="([HG]?\d+)">([^<]+)<\/w>/gi, function(match, code, word) {
            return word + ' <a href="strong://' + code + '" style="text-decoration:none;"><font color="' + Theme.highlightColor + '"><sup>' + code + '</sup></font></a>'
        })

        formatted = formatted.replace(/<f>S:([HG]?\d+)<\/f>/gi, function(match, code) {
            return ' <a href="strong://' + code + '" style="text-decoration:none;"><font color="' + Theme.highlightColor + '"><sup>' + code + '</sup></font></a>'
        })

        return formatted
    }

    function toggleVerseSelection(vNum) {
        var list = selectedVerses.slice()
        var idx = list.indexOf(vNum)
        if (idx >= 0) {
            list.splice(idx, 1)
        } else {
            list.push(vNum)
        }
        selectedVerses = list
        console.log("[DEBUG] Toggled verse:", vNum, "| Currently selected verses:", JSON.stringify(selectedVerses))
    }

    function isVerseSelected(vNum) {
        return selectedVerses.indexOf(vNum) >= 0
    }

    SlideshowView {
        id: slideshow
        anchors.fill: parent
        model: 3
        currentIndex: 1
        clip: true

        itemWidth: width
        itemHeight: height

        property int activeIndex: 1

        onMovementEnded: {
            if (isUpdatingBuffer) return

            if (currentIndex !== activeIndex) {
                var delta = (currentIndex - activeIndex)
                if (delta === -2) delta = 1
                if (delta === 2) delta = -1

                var targetRef = getAdjacentChapterRef(selectedBookId, selectedBookName, selectedChapter, delta)
                if (targetRef) {
                    selectedBookId = targetRef.bookId
                    selectedBookName = targetRef.bookName
                    selectedChapter = targetRef.chapter
                    activeIndex = currentIndex
                    updateBufferCircular(delta)
                } else {
                    slideshow.currentIndex = activeIndex
                }
            }
        }

        delegate: SilicaFlickable {
            id: chapterFlickable
            width: slideshow.width
            height: slideshow.height

            property var pageData: page.bufferSlots[index] ? page.bufferSlots[index] : { bookId: "", bookName: "", chapter: 0, verses: [] }

            contentHeight: contentColumn.height + Theme.paddingLarge

            function scrollToVerseIndex(verseNum) {
                var verseIdx = verseNum - 1
                if (verseIdx < 0 || verseIdx >= verseRepeater.count) return
                var item = verseRepeater.itemAt(verseIdx)
                if (item) {
                    var targetY = verseListColumn.y + item.y - Math.max(Theme.paddingMedium, (chapterFlickable.height - item.height) / 2)
                    var maxScroll = Math.max(0, chapterFlickable.contentHeight - chapterFlickable.height)
                    chapterFlickable.contentY = Math.min(Math.max(0, targetY), maxScroll)
                }
            }

            PullDownMenu {
                MenuItem {
                    text: qsTr("Get more modules")
                    onClicked: pageStack.push(Qt.resolvedUrl("ModuleDownloaderPage.qml"))
                }

                MenuItem {
                    text: qsTr("Select Bible translation")
                    enabled: page.biblesList.length > 0
                    onClicked: {
                        var pageObj = pageStack.push(Qt.resolvedUrl("ModuleSelectPage.qml"), {
                            "biblesList": page.biblesList,
                            "currentModule": page.selectedModule
                        })
                        pageObj.moduleSelected.connect(function(modName) {
                            page.selectedModule = modName
                            page.initializeBuffer()
                        })
                    }
                }

                MenuItem {
                    text: qsTr("Bookmarks")
                    onClicked: pageStack.push(Qt.resolvedUrl("BookmarksPage.qml"))
                }

                MenuItem {
                    text: qsTr("Search")
                    enabled: page.selectedModule !== ""
                    onClicked: {
                        pageStack.push(Qt.resolvedUrl("SearchPage.qml"), {
                            "currentModule": page.selectedModule,
                            "currentBookId": page.selectedBookId
                        })
                    }
                }

                MenuItem {
                    text: qsTr("Choose passage")
                    enabled: page.selectedModule !== ""
                    onClicked: {
                        var dialog = pageStack.push(Qt.resolvedUrl("SelectPage.qml"), {
                            "moduleName": page.selectedModule
                        })
                        dialog.passageSelected.connect(function(bookId, bookName, chapter, verse) {
                            page.selectedBookId = bookId
                            page.selectedBookName = bookName
                            page.selectedChapter = chapter
                            page.initializeBuffer()
                            if (verse > 1) {
                                page.scrollToVerse(verse)
                            }
                        })
                    }
                }
            }

            PushUpMenu {
                MenuItem {
                    text: qsTr("Commentary")
                    onClicked: {
                        pageStack.push(Qt.resolvedUrl("CommentaryPage.qml"), {
                            "selectedBibleModule": page.selectedModule,
                            "bookId": page.selectedBookId,
                            "bookName": page.selectedBookName,
                            "chapter": page.selectedChapter
                        })
                    }
                }

                MenuItem {
                    text: qsTr("Dictionary")
                    onClicked: pageStack.push(Qt.resolvedUrl("DictionaryPage.qml"))
                }

                MenuItem {
                    text: qsTr("Bible Maps")
                    onClicked: pageStack.push(Qt.resolvedUrl("MapPage.qml"))
                }

                MenuItem {
                    text: qsTr("Study Notes")
                    onClicked: pageStack.push(Qt.resolvedUrl("StudyNotesPage.qml"))
                }

                MenuItem {
                    text: qsTr("Settings")
                    onClicked: pageStack.push(Qt.resolvedUrl("SettingsPage.qml"))
                }
            }

            Column {
                id: contentColumn
                width: parent.width
                spacing: Theme.paddingMedium

                PageHeader {
                    id: pageHeader
                    title: pageData.bookName !== ""
                           ? (pageData.bookName + " " + pageData.chapter)
                           : qsTr("Captain's Bible")

                    extraContent.children: [
                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.leftMargin: Theme.horizontalPageMargin
                            spacing: confRibbonCount.value > 5 ? Theme.paddingSmall : Theme.paddingLarge

                            Repeater {
                                model: page.getActiveRibbonsModel()

                                delegate: BackgroundItem {
                                    id: ribbonItemContainer
                                    width: Theme.iconSizeSmall
                                    height: Theme.iconSizeMedium

                                    RibbonIcon {
                                        id: rIcon
                                        anchors.centerIn: parent
                                        ribbonColor: modelData.color
                                        isSet: modelData.conf.value !== ""
                                        isActive: page.isRibbonActive(modelData.conf)
                                        labelText: modelData.id.toString()
                                    }

                                    onClicked: {
                                        if (modelData.conf.value !== "") {
                                            page.jumpToRibbon(modelData.conf)
                                        } else {
                                            page.saveRibbon(modelData.conf)
                                            rIcon.flash()
                                        }
                                    }

                                    onPressAndHold: {
                                        page.saveRibbon(modelData.conf)
                                        rIcon.flash()
                                    }
                                }
                            }
                        }
                    ]
                }

                Label {
                    width: parent.width - (2 * Theme.horizontalPageMargin)
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !pageData.verses || pageData.verses.length === 0
                    text: "<p style='color:gray; text-align:center;'>" + qsTr("No text available or select a passage from the menu.") + "</p>"
                    textFormat: Text.RichText
                    wrapMode: Text.Wrap
                    font.pixelSize: Theme.fontSizeMedium
                }

                Column {
                    id: verseListColumn
                    width: parent.width - (2 * Theme.horizontalPageMargin)
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: Theme.paddingMedium

                    Repeater {
                        id: verseRepeater
                        model: pageData.verses ? pageData.verses : []

                        delegate: ListItem {
                            id: verseDelegate
                            width: parent.width
                            contentHeight: verseCol.implicitHeight + Theme.paddingSmall

                            property bool expanded: false
                            property var vData: (modelData && typeof modelData === "object") ? modelData : ({})
                            property bool hasNote: !!(vData && vData.hasFootnote)
                            property bool bookmarked: page.isBookmarked(vData)
                            property bool isSelected: page.isVerseSelected(vData.verse)

                            highlighted: isSelected || down

                            menu: ContextMenu {
                                id: verseContextMenu

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: Theme.paddingLarge
                                    height: Theme.itemSizeSmall

                                    IconButton {
                                        icon.source: verseDelegate.bookmarked
                                                     ? "image://theme/icon-m-attach"
                                                     : "image://theme/icon-m-attach?color=" + Theme.secondaryColor
                                        onClicked: {
                                            page.toggleBookmark(verseDelegate.vData)
                                            verseDelegate.bookmarked = page.isBookmarked(verseDelegate.vData)
                                            verseContextMenu.close()
                                        }
                                    }

                                    IconButton {
                                        icon.source: "image://theme/icon-m-clipboard"
                                        onClicked: {
                                            var vNum = verseDelegate.vData.verse
                                            var displayBookName = confUseShortBookNames.value ? page.selectedBookId : page.selectedBookName
                                            var formattedStr = bibleManager.formatVersesForClipboard(
                                                page.selectedModule,
                                                page.selectedBookId,
                                                displayBookName,
                                                page.selectedChapter,
                                                vNum,
                                                vNum,
                                                confCopyPlacement.value,
                                                confShowVerseNums.value,
                                                confDelimiter.value,
                                                confRangeDash.value
                                            )
                                            Clipboard.text = formattedStr
                                            verseContextMenu.close()
                                        }
                                    }

                                    IconButton {
                                        icon.source: "image://theme/icon-m-edit"
                                        onClicked: {
                                            var vNum = verseDelegate.vData.verse
                                            var existingNote = bibleManager.getNoteForVerse(page.selectedBookId, page.selectedChapter, vNum)

                                            pageStack.push(Qt.resolvedUrl("NoteEditorPage.qml"), {
                                                "bookId": page.selectedBookId,
                                                "bookName": page.selectedBookName,
                                                "chapter": page.selectedChapter,
                                                "verseStart": vNum,
                                                "verseEnd": vNum,
                                                "existingNote": existingNote
                                            })
                                            verseContextMenu.close()
                                        }
                                    }
                                }

                                MenuItem {
                                    text: qsTr("Verse commentaries")
                                    onClicked: {
                                        pageStack.push(Qt.resolvedUrl("VerseCommentaryPage.qml"), {
                                            "selectedBibleModule": page.selectedModule,
                                            "bookId": page.selectedBookId,
                                            "bookName": page.selectedBookName,
                                            "chapter": page.selectedChapter,
                                            "verse": model.verse !== undefined ? model.verse : (index + 1)
                                        })
                                    }
                                }

                                MenuItem {
                                    text: qsTr("Select multiple")
                                    onClicked: {
                                        console.log("[DEBUG] 'Select multiple' menu item clicked for verse:", modelData.verse)
                                        page.selectionMode = true
                                        page.toggleVerseSelection(modelData.verse)
                                    }
                                }
                            }

                            onClicked: {
                                if (page.selectionMode) {
                                    console.log("[DEBUG] Verse item tapped while in selectionMode. Verse:", vData.verse)
                                    page.toggleVerseSelection(vData.verse)
                                } else if (verseDelegate.hasNote) {
                                    verseDelegate.expanded = !verseDelegate.expanded
                                }
                            }

                            Column {
                                id: verseCol
                                width: parent.width
                                anchors.top: parent.top
                                anchors.topMargin: Theme.paddingExtraSmall
                                spacing: Theme.paddingExtraSmall

                                Label {
                                    id: verseLabel
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    textFormat: Text.RichText
                                    font.pixelSize: Theme.fontSizeMedium
                                    color: verseDelegate.bookmarked ? Theme.highlightColor : Theme.primaryColor

                                    TextMetrics {
                                        id: verseNumberMetrics
                                        font.pixelSize: verseLabel.font.pixelSize
                                        font.family: verseLabel.font.family
                                        font.bold: true
                                        text: "\u00a0" + verseDelegate.vData.verse + "\u00a0"
                                    }

                                    Rectangle {
                                        visible: verseDelegate.hasNote
                                        x: 0
                                        y: 0
                                        width: verseNumberMetrics.advanceWidth
                                        height: verseNumberMetrics.height
                                        color: "transparent"
                                        border.color: Theme.highlightColor
                                        border.width: 1
                                        radius: 0
                                    }

                                    text: {
                                        if (!verseDelegate.vData || typeof verseDelegate.vData.verse === "undefined") return ""

                                        var vNum = verseDelegate.vData.verse
                                        var rawText = verseDelegate.expanded
                                                      ? (verseDelegate.vData.textWithMarkers || verseDelegate.vData.text || "")
                                                      : (verseDelegate.vData.text || "")

                                        var vNumFormatted = verseDelegate.hasNote
                                            ? "<b>&nbsp;" + vNum + "&nbsp;</b>"
                                            : "<b>" + vNum + "</b>"

                                        var formattedText = page.formatStrongLinks(rawText)

                                        return vNumFormatted + " " + formattedText
                                    }

                                    onLinkActivated: {
                                        var linkStr = link.toString()
                                        if (linkStr.indexOf("strong://") === 0) {
                                            var strongCode = linkStr.replace("strong://", "")
                                            pageStack.push(Qt.resolvedUrl("DictionaryPage.qml"), {
                                                "initialTopic": strongCode
                                            })
                                        }
                                    }
                                }

                                Label {
                                    id: noteLabel
                                    width: parent.width
                                    wrapMode: Text.Wrap
                                    textFormat: Text.RichText
                                    font.pixelSize: Theme.fontSizeExtraSmall
                                    font.italic: true
                                    color: Theme.secondaryColor
                                    visible: verseDelegate.expanded && verseDelegate.hasNote
                                    text: (verseDelegate.vData && verseDelegate.vData.footnote) ? verseDelegate.vData.footnote : ""
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
