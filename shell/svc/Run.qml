pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// one command and what to do with its answer: Run.go(["hostname"], (said, code) => ...). input goes in through stdin, for passwords
Singleton {
    id: root
    // NAME TAB VALUE on every line
    function table(text) { const all = {}; for (const line of text.split("\n")) { const at = line.indexOf("\t"); if (at > 0) all[line.slice(0, at)] = line.slice(at + 1); } return all; }
    function script(name, args, done, input) { go(["bash", Quickshell.shellPath("svc/" + name + ".sh"), ...args], done, input); }
    function go(command, done, input) {
        const one = maker.createObject(root, { done: done ?? null, input: input ?? "", stdinEnabled: !!input, command });
        one.running = true;
    }
    Component {
        id: maker
        Process {
            id: one
            property var done
            property string input
            stdout: StdioCollector { id: out }
            onStarted: if (input) { write(input); stdinEnabled = false; }
            onExited: code => {
                try { if (done) done(out.text, code); }
                catch (e) { if (!/Invalid write to global property|root is not defined/.test(e)) console.warn(e, e.stack); } // that page is closed already
                one.destroy();
            }
        }
    }
}
