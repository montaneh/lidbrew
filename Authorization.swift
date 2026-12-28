import Foundation

enum Authorization {
    static let helper = "/Library/PrivilegedHelperTools/com.montaneh.taskpresso-\(getuid())"
    static let rule = "/private/etc/sudoers.d/taskpresso-\(getuid())"
    static var installed:Bool {
        FileManager.default.isExecutableFile(atPath:helper)
    }
    static func quote(_ s:String) -> String {
        "'" + s.replacingOccurrences(of:"'",with:"'\\''") + "'"
    }
    // Only a root-owned, fixed program can run without prompting. It accepts
    // no arguments, only a validated lease identifier and bounded options.
    static var program:String {
        #"""
        #!/bin/bash -p
        set -eu
        export PATH=/usr/bin:/bin:/usr/sbin:/sbin
        IFS=' ' read -r token pid duration ac extra
        [[ "$token" =~ ^[A-F0-9-]{36}$ && "$pid" =~ ^[1-9][0-9]{0,7}$ ]] || exit 64
        [[ "$ac" =~ ^[01]$ && -z "$extra" ]] || exit 64
        case "$duration" in 0|3600|14400|28800|43200) ;; *) exit 64;; esac
        dir="/private/tmp/Taskpresso-$token"
        [ ! -L "$dir" ] && [ "$(/usr/bin/stat -f %u "$dir")" = "$SUDO_UID" ] || exit 64
        set -- "$dir" "$pid" "$duration" "$ac"
        """# + "\n" + guardScript
    }
    static func admin(_ script:String) throws -> Process {
        let apple = "on run argv\n do shell script (item 1 of argv) with administrator privileges\nend run"
        return try run("/usr/bin/osascript",["-e",apple,script])
    }
    static func configure(_ enable:Bool) throws {
        let install = """
        set -eu
        umask 077
        for dir in /private/etc/sudoers.d /Library/PrivilegedHelperTools; do [ -d "$dir" ] || /usr/bin/install -d -o root -g wheel -m 755 "$dir"; done
        tmp=$(/usr/bin/mktemp -d /private/var/root/taskpresso.XXXXXXXX)
        trap '/bin/rm -f "$tmp/helper" "$tmp/rule"; /bin/rmdir "$tmp"' EXIT
        printf '%s\\n' \(quote(program)) > "$tmp/helper"
        /bin/bash -n "$tmp/helper"
        printf '%s\\n' '#\(getuid()) ALL=(root) NOPASSWD: NOSETENV: \(helper) ""' > "$tmp/rule"
        /usr/sbin/visudo -cf "$tmp/rule"
        /usr/bin/install -o root -g wheel -m 755 "$tmp/helper" \(helper)
        /usr/bin/install -o root -g wheel -m 440 "$tmp/rule" \(rule)
        """
        let p = try admin(enable ? install : "/bin/rm -f \(rule) \(helper)")
        p.waitUntilExit()
        guard p.terminationStatus == 0, installed == enable else { throw CocoaError(.userCancelled) }
    }
    static func launch(_ token:String,seconds:Int,ac:Bool) throws -> Process {
        let p = Process(), pipe = Pipe()
        p.executableURL = URL(fileURLWithPath:"/usr/bin/sudo")
        p.arguments = ["-n","--",helper]
        p.standardInput = pipe
        try p.run()
        try pipe.fileHandleForWriting.write(contentsOf:Data("\(token) \(getpid()) \(seconds) \(ac ? 1 : 0)\n".utf8))
        try pipe.fileHandleForWriting.close()
        return p
    }
}
