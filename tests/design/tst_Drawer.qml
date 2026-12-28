import QtQuick
import QtTest
import "." as Ambar
Item {
    id: window
    width: 420
    height: 760
    Ambar.Drawer {
        id: drawer
        speed: 0
        height: 690
        width: 360
        active: true
        stats: ({notices: [{id: 1, app: "Ambar", title: "Hello", body: "Body", live: true, actionable: true}]})
        plugins: ({sample: {enabled: true, name: "Launcher"}, inactive: {enabled: false, name:"Off"}})
    }
    SignalSpy { id: invokeSpy; target: drawer; signalName: "invoke" }
    SignalSpy { id: pluginSpy; target: drawer; signalName: "launchPlugin" }
    SignalSpy { id: closeSpy; target: drawer; signalName: "close" }
    TestCase {
        name: "Drawer"
        when: windowShown
        function test_actions() {
            const names = [["quickNetwork", "network"],["quickQuiet","quiet"],["quickRecord","record"],["quickOutput","audio-output"],["quickSettings","settings"]]
            verify(findChild(drawer,"quickAwake") === null)
            names.forEach((pair,i) => {
                const button = findChild(drawer,pair[0])
                verify(button.visible)
                mouseClick(button)
                compare(Array.from(invokeSpy.signalArguments[i]), [pair[1], pair[1] === "record" ? "screen-audio" : ""])
            })
            drawer.recording = true
            const record = findChild(drawer,"quickRecord")
            compare(record.symbol, "square")
            mouseClick(record)
            compare(Array.from(invokeSpy.signalArguments[5]),["record-stop",""])
            mouseClick(findChild(drawer, "plugin-sample"))
            compare(pluginSpy.signalArguments[0][0], "sample")
            compare(findChild(drawer, "plugin-inactive"), null)
            const wifi = findChild(drawer,"quickNetwork")
            drawer.link = "wifi"
            compare(wifi.symbol, "wifi")
            drawer.link = "offline"
            compare(wifi.symbol, "wifi-off")
            wifi.forceActiveFocus()
            keyClick(Qt.Key_Return)
            compare(Array.from(invokeSpy.signalArguments[6]), ["network",""])
            keyClick(Qt.Key_Escape)
            compare(closeSpy.count,1)
        }
        function test_refreshDuringClose() {
            const original = drawer.stats
            const list = findChild(drawer, "notificationList")
            drawer.active = true
            for (let i = 0; i < 6; ++i) {
                drawer.stats = {notices: [{id: 10 + i, app: "Test", title: "A", body: "Test"}, {id: 20}]}
                tryCompare(list, "count", 2)
                wait(18)
                drawer.showBody = !drawer.showBody
                drawer.stats = {notices: null}
                tryCompare(list, "count", 0)
                wait(18)
            }
            drawer.stats = original
        }
        function test_notifications(){
            invokeSpy.clear()
            const list = findChild(drawer,"notificationList")
            compare(list.count,1)
            mouseClick(list,56,28)
            compare(Array.from(invokeSpy.signalArguments[0]), ["open-note","1"])
            mouseClick(findChild(drawer,"removeAlert1"))
            compare(Array.from(invokeSpy.signalArguments[1]), ["dismiss-note","1"])
            compare(list.count,0)
            drawer.stats = {notices: [{id: 2, app:"System",title:"Ready",body:"Body",live:false}]}
            compare(list.count,1)
            mouseClick(findChild(drawer,"clearInbox"))
            compare(Array.from(invokeSpy.signalArguments[2]),["clear-notices",""])
            compare(list.count,0)
            drawer.active = false
            verify(!drawer.shown)
        }
    }
}
