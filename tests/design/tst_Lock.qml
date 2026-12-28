pragma ComponentBehavior: Bound
import QtQuick
import QtTest

Item {
    width: 1024; height: 768
    LockView {
        id: lock
        objectName: "lock"
        anchors.fill: parent
        prefs: ({animations: false, lockMedia: true, lockMotion: 650})
        wallpaper: Qt.resolvedUrl("../bridge.webp")
        track: ({title:"Test", cover: Qt.resolvedUrl("../bridge.webp").toString(), playing:true})
    }
    TestCase {
        name: "Lock"
        when: windowShown
        function test_motionAndView() {
            verify(lock.reduced);
            compare(lock.speed,0);
            lock.prompt();
            verify(lock.authenticating);
            compare(lock.blend,1);
            lock.field.text = "sample";
            lock.home();
            compare(lock.field.text,"");
            verify(!lock.authenticating);
            lock.approved = true;
            compare(lock.exitProgress,1);
        }
    }
}
