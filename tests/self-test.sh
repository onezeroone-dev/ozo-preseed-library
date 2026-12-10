#!/bin/sh
# Self-test for tests/run-tests.sh: checks that the suite catches what it
# claims to catch.
#
# No broken preseed is kept in the repo, because the web server would
# publish it and run-tests.sh would test it. Instead, each case copies the
# real preseed, or the fixture tests/fixtures/static-server.cfg.txt, into a
# temporary folder, breaks it with a text substitution, runs run-tests.sh on
# that folder, and checks both the exit code and the expected FAIL message. A substitution that doesn't apply (for example
# because the preseed changed) stops the self-test with exit 2, so a case
# can't pass by testing an unbroken file.
#
# Cases, by family (one broken copy per check and per branch):
#   baseline   green runs of the real preseed and of the fixture
#   x01-x07    each missing tool (exit 2), an empty folder, and a python3
#              that fails to extract or fails silently, and a self-test that
#              ends early, fails or passes
#   s01-s09    the installer's own parser: comments, backslashes, globs,
#              CRLF and duplicates
#   c01        a setting with an unknown type
#   k01-k02    ShellCheck findings
#   v01-v05    the header's release and mirror/suite
#   h01-h04    HTTPS only
#   n01-n15    the header URL, the boot line and the static network
#   r01-r13    the pinned requirements: changes made consistently everywhere
#              (r01-r04), the guest's password expiry (r05), lab files, which
#              don't belong here (r06-r08), and the host name (r10-r13)
#   g01-g02    the guest's layout for BIOS and UEFI
#   w01-w43    the password expiry and other ways to set a password
#   d01-d25    the target disk and the disk guard (d20-d21: a guard that
#              also checks a second disk; d22-d25: ways to reach the real
#              /sys, refused)
#   l01-l08    a guided_size smaller than the logical volumes, one the checks
#              can't read, or one that fills the volume group, so the last
#              volume outgrows its maximum
#   ssh01-ssh25  SSH by key only, and the guest's opt-in to passwords
#   u01-u22    automatic updates
#   fw01-fw04  firewall commands
#   sh01-sh10  shell the checks can't follow, and unchecked files
#   z01-z15    OpenZFS from contrib with DKMS (or zfsutils-linux, also from
#              late_command or with an architecture): headers, contrib, the
#              ARC cap as the last value read and at least 64 MiB, not set on
#              the kernel line, and modprobe.d changed only by the echo writes
#   p01-p21    copies that must still pass
#   f01-f03    discovery: an upper-case extension, a symbolic link, a subfolder
#
# Requirements: the same as run-tests.sh. Run from the repo root, inside the
# WSL distro Debian or any Debian host:
#   sh tests/self-test.sh
# run-tests.sh runs this self-test too when it's called with no folder.
# It exits 0 if every case passes, 1 if any case fails, and 2 if a case
# couldn't be built.

# main function; holds the whole script, so the shell reads all of it before it runs any, and a change to the file during a run can't cut the run short. Its body isn't indented, because some of its strings span lines
main() {
# Treat unset variables as errors
set -u

# Set paths
TESTS_DIR=$(cd "$(dirname "$0")" && pwd) || exit 2
REPO_DIR=$(dirname "$TESTS_DIR")
RUN_TESTS="$TESTS_DIR/run-tests.sh"
GUEST="$REPO_DIR/ozo-debian-13-guest.cfg"
# The fixture covers what the published examples don't: a static address, a root password, SSH by key only and ZFS
STATIC="$TESTS_DIR/fixtures/static-server.cfg.txt"

# Create a work directory, removed on exit
WORK_DIR=$(mktemp -d) || exit 2
trap 'rm -rf "$WORK_DIR"' EXIT

# Control variables; count the cases
PASSED=0
FAILED=0
CASE_DIR=""
CASE_FILE=""

# new_case function; start a case with a copy of a preseed (usage: new_case <name> <source> [<file name>])
new_case() {
    CASE_DIR="$WORK_DIR/$1"
    mkdir -p "$CASE_DIR"
    CASE_FILE="$CASE_DIR/${3:-$(basename "$2" .txt)}"
    # Copy the preseed with LF line endings, so substitutions match
    tr -d '\r' < "$2" > "$CASE_FILE"
}

# sub function; replace the first match of <old> with <new> in a file, or stop the self-test; \n in <old> and <new> is a newline (usage: sub <old> <new> [<file>])
sub() {
    # Determine if the substitution fails
    if ! python3 -I -c '
import sys
path, old, new = sys.argv[1], sys.argv[2].replace("\\n", "\n"), sys.argv[3].replace("\\n", "\n")
with open(path, encoding="utf-8") as handle:
    text = handle.read()
if old not in text:
    sys.exit(1)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    handle.write(text.replace(old, new, 1))
' "${3:-$CASE_FILE}" "$1" "$2"; then
        # Substitution didn't apply; stop, because the case would test an unbroken file
        echo "ERROR: case '$(basename "$CASE_DIR")': '$1' not found in ${3:-$CASE_FILE}" >&2
        exit 2
    fi
}

# sub_all function; replace every match of <old> with <new> in the case file, or stop the self-test (usage: sub_all <old> <new>)
sub_all() {
    # Determine if the substitution fails
    if ! python3 -I -c '
import sys
path, old, new = sys.argv[1], sys.argv[2].replace("\\n", "\n"), sys.argv[3].replace("\\n", "\n")
with open(path, encoding="utf-8") as handle:
    text = handle.read()
if old not in text:
    sys.exit(1)
with open(path, "w", encoding="utf-8", newline="\n") as handle:
    handle.write(text.replace(old, new))
' "$CASE_FILE" "$1" "$2"; then
        # Substitution didn't apply; stop, because the case would test an unbroken file
        echo "ERROR: case '$(basename "$CASE_DIR")': '$1' not found in $CASE_FILE" >&2
        exit 2
    fi
}

# run_shimmed function; run the suite on the repo with another PATH, and check its exit code and message (usage: run_shimmed <name> <PATH> <exit code> <message>)
run_shimmed() {
    PATH="$2" "$SH" "$RUN_TESTS" "$REPO_DIR" > "$WORK_DIR/$1.log" 2>&1
    got=$?
    # Determine if the suite gave the expected exit code and message
    if [ "$got" -eq "$3" ] && grep -F -q -e "$4" "$WORK_DIR/$1.log"; then
        # Suite caught it; count the case as passed
        PASSED=$((PASSED + 1))
        echo "  ok: $1"
    else
        # Suite missed it; show its output and count the case as failed
        FAILED=$((FAILED + 1))
        echo "  FAIL: $1: exit $got, expected $3 with \"$4\""
        sed 's/^/    | /' "$WORK_DIR/$1.log"
    fi
}

# stubbed function; run the whole suite on a small copy of the repo whose self-test.sh is one command, and check the exit code and message (usage: stubbed <name> <command> <exit code> <message>)
stubbed() {
    CASE_DIR="$WORK_DIR/$1"
    mkdir -p "$CASE_DIR/tests"
    cp "$RUN_TESTS" "$TESTS_DIR/pscheck.py" "$CASE_DIR/tests/"
    copy="$CASE_DIR/$(basename "$GUEST")"
    tr -d '\r' < "$GUEST" > "$copy"
    printf '%s\n' "$2" > "$CASE_DIR/tests/self-test.sh"
    sh "$CASE_DIR/tests/run-tests.sh" > "$WORK_DIR/$1.log" 2>&1
    got=$?
    # Determine if the suite gave the expected exit code and message
    if [ "$got" -eq "$3" ] && grep -F -q -e "$4" "$WORK_DIR/$1.log"; then
        # Suite caught it; count the case as passed
        PASSED=$((PASSED + 1))
        echo "  ok: $1"
    else
        # Suite missed it; show its output and count the case as failed
        FAILED=$((FAILED + 1))
        echo "  FAIL: $1: exit $got, expected $3 with \"$4\""
        sed 's/^/    | /' "$WORK_DIR/$1.log"
    fi
}

# expect function; run the suite on the case folder and check its exit code and messages (usage: expect <exit code> [<message>...])
expect() {
    want=$1
    shift
    name=$(basename "$CASE_DIR")
    sh "$RUN_TESTS" "$CASE_DIR" > "$WORK_DIR/$name.log" 2>&1
    got=$?
    problems=""
    # Determine if the exit code is wrong
    if [ "$got" -ne "$want" ]; then
        # Exit code is wrong; record it
        problems="exit $got, expected $want"
    fi
    # Iterate over the expected messages; record any that are missing
    for message in "$@"; do
        # Determine if the message is missing
        if ! grep -F -q -e "$message" "$WORK_DIR/$name.log"; then
            # Message is missing; record it
            problems="$problems; missing '$message'"
        fi
    done
    # Determine if the case passed
    if [ -z "$problems" ]; then
        # Case passed; count it
        PASSED=$((PASSED + 1))
        echo "  ok: $name"
    else
        # Case failed; show the suite's output and count it
        FAILED=$((FAILED + 1))
        echo "  FAIL: $name: ${problems#; }"
        sed 's/^/    | /' "$WORK_DIR/$name.log"
    fi
}

# Print the heading
echo "== self-test of tests/run-tests.sh"

# Baseline: the real preseed passes, and so does the fixture
new_case baseline "$GUEST"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case baseline-fixture "$STATIC"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

# The suite trusts the self-test only if it exits 0 and says that every case passed
stubbed x05-self-test-ends-early "exit 0" 1 "FAIL tests/self-test.sh: it exited 0 without saying that all its cases passed"
stubbed x06-self-test-fails "echo 'SELF-TEST: all 5 case(s) passed.'; exit 1" 1 "FAIL tests/self-test.sh: the suite doesn't catch everything it should"
stubbed x07-self-test-passes "echo 'SELF-TEST: all 5 case(s) passed.'; exit 0" 0 "SUMMARY: all checks passed for 1"

# A missing tool: each required tool in turn is left off PATH
SH=$(command -v sh)
REAL_PYTHON=$(command -v python3)
# Iterate over the required tools; leave each one out in turn
for missing in debconf-set-selections shellcheck python3; do
    CASE_DIR="$WORK_DIR/x01-missing-$missing"
    mkdir -p "$CASE_DIR/bin"
    # Iterate over the other tools; link each into the case's bin folder
    for tool in dirname debconf-set-selections shellcheck python3; do
        # Determine if this is the tool left out
        if [ "$tool" != "$missing" ]; then
            ln -s "$(command -v "$tool")" "$CASE_DIR/bin/$tool"
        fi
    done
    # Run the suite with only that bin folder on PATH
    run_shimmed "x01-missing-$missing" "$CASE_DIR/bin" 2 "ERROR: '$missing' not found"
done

# A python3 that fails when asked to extract, and one that fails silently when asked to lint
# Iterate over the two failures: (case, subcommand, message)
for spec in "x03-extract-fails:extract:FAIL: could not extract the shell command settings" \
        "x04-lint-fails-silently:lint:FAIL: policy and regression checks failed with no output"; do
    name=${spec%%:*}
    rest=${spec#*:}
    subcommand=${rest%%:*}
    message=${rest#*:}
    CASE_DIR="$WORK_DIR/$name"
    mkdir -p "$CASE_DIR/bin"
    # Write the shim: run-tests.sh calls "python3 -I <pscheck.py> <subcommand> ..."; the $3 and $@ are for the shim
    # shellcheck disable=SC2016
    printf '#!/bin/sh\nif [ "$3" = "%s" ]; then exit 1; fi\nexec "%s" "$@"\n' "$subcommand" "$REAL_PYTHON" > "$CASE_DIR/bin/python3"
    chmod 0755 "$CASE_DIR/bin/python3"
    run_shimmed "$name" "$CASE_DIR/bin:$PATH" 1 "$message"
done

# An empty folder
CASE_DIR="$WORK_DIR/x02-empty"
mkdir -p "$CASE_DIR"
expect 1 "ERROR: no *.cfg files found"

# Release detection
new_case v01-no-header "$STATIC"
sub "# Version     : Debian 13 (trixie)\n" ""
expect 1 "version: no '# Version : Debian N (codename)' header line"
new_case v02-suite-mismatch "$STATIC"
sub "mirror/suite string trixie" "mirror/suite string bookworm"
expect 1 "version: header says trixie but mirror/suite is 'bookworm'"
new_case v03-wrong-codename "$STATIC"
sub "Debian 13 (trixie)" "Debian 13 (bookworm)"
expect 1 "version: header says Debian 13 (bookworm), but Debian 13 is trixie"
new_case v04-no-suite "$STATIC"
sub "d-i mirror/suite string trixie\n" ""
expect 1 "version: no mirror/suite setting"
new_case v05-unknown-release "$STATIC"
sub "Debian 13 (trixie)" "Debian 15 (duke)"
expect 1 "version: header says Debian 15, which the checks don't know"

# debconf-set-selections
new_case c01-unknown-type "$STATIC"
sub "d-i mirror/suite string trixie" "d-i mirror/suite string trixie\nd-i ozo/test strng x"
expect 1 "debconf-set-selections --checkonly: warning: Unknown type strng" "parse: line"

# ShellCheck on the command settings
new_case k01-shellcheck-late "$STATIC"
# The $ is preseed text, not a shell expansion, and the final \ is a preseed line continuation
# shellcheck disable=SC2016,SC1003
sub "    set -e; \\" '    set -e; \\n    cd $HOME; \'
expect 1 "FAIL: shellcheck -s sh preseed-late_command.sh"
new_case k02-shellcheck-guard "$STATIC"
# The $ is preseed text, not a shell expansion
# shellcheck disable=SC2016
sub 'if ! test "$size"' 'if ! test $size'
expect 1 "FAIL: shellcheck -s sh partman-early_command.sh"

# The pinned requirements: a change made consistently everywhere still fails
new_case r01-guest-disk-everywhere "$GUEST"
sub_all "vda" "sda"
expect 1 "requirements: partman-auto/disk is '/dev/sda', expected '/dev/vda'" "requirements: grub-installer/bootdev is '/dev/sda', expected '/dev/vda'"
new_case r02-guest-root-unlocked "$GUEST"
sub "d-i passwd/root-login boolean false" "d-i passwd/root-login boolean true\nd-i passwd/root-password password password\nd-i passwd/root-password-again password password"
sub "in-target chage -d 0 user" "in-target chage -d 0 root; in-target chage -d 0 user"
expect 1 "requirements: passwd/root-login is 'true', expected 'false'" "ssh: openssh-server/password-authentication is 'true', expected 'false'" "ssh: preseed/late_command writes no /target/etc/ssh/sshd_config.d/*.conf drop-in"
new_case r03-guest-username-everywhere "$GUEST"
sub "passwd/username string user" "passwd/username string bob"
sub "in-target chage -d 0 user" "in-target chage -d 0 bob"
expect 1 "requirements: passwd/username is 'bob', expected 'user'"
new_case r04-guest-no-user "$GUEST"
sub "d-i passwd/make-user boolean true" "d-i passwd/make-user boolean false"
expect 1 "requirements: passwd/make-user is 'false', expected 'true'"
# The example guest: its user's password expiry, SSH, swap and firmware
new_case r05-guest-no-chage "$GUEST"
sub "; \\\n    in-target chage -d 0 user" ""
expect 1 "policy: account 'user' has a password but preseed/late_command has no top-level 'in-target chage -d 0 user'"
new_case ssh19-guest-permit-root "$GUEST"
sub "openssh-server/permit-root-login boolean true" "openssh-server/permit-root-login boolean false"
expect 1 "ssh: openssh-server/permit-root-login is 'false', expected 'true'"
new_case l08-guest-guided-size-max "$GUEST"
sub "guided_size string 21 GB" "guided_size string max"
expect 1 "lvm: partman-auto-lvm/guided_size is 'max', so the last logical volume takes all the free space, whatever its maximum"
new_case g01-guest-no-bios "$GUEST"
sub "method{ biosgrub }" "method{ keep }"
expect 1 "firmware: partman-auto/expert_recipe has no method{ biosgrub } partition, so the guest can't boot with BIOS"
new_case g02-guest-no-uefi "$GUEST"
sub "method{ efi } format{ }" "method{ keep }"
expect 1 "firmware: partman-auto/expert_recipe has no method{ efi } partition, so the guest can't boot with UEFI"
# Lab files don't belong in this library: found by their first header line, header URL or file name
new_case r06-lab-header-line "$GUEST"
sub "# Preseed for a Debian 13 KVM guest" "# Preseed for the OZO Linux Lab Debian VM"
expect 1 "requirements: 'ozo-debian-13-guest.cfg' looks like an OZO Linux Lab file"
new_case r07-lab-header-url "$GUEST" other.cfg
sub_all "preseed/ozo-debian-13-guest.cfg" "preseed/ozo-linux-lab-x.cfg"
expect 1 "requirements: 'other.cfg' looks like an OZO Linux Lab file"
new_case r08-lab-file-name "$GUEST" ozo-linux-lab-x.cfg
sub_all "preseed/ozo-debian-13-guest.cfg" "preseed/ozo-linux-lab-x.cfg"
expect 1 "requirements: 'ozo-linux-lab-x.cfg' looks like an OZO Linux Lab file"

# Shell the checks can't follow: they fail closed
new_case sh01-eval "$STATIC"
sub "in-target chage -d 0 root" "eval true; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command runs 'eval', which the checks can't follow"
new_case sh02-case "$STATIC"
sub "in-target chage -d 0 root" "case x in x) true ;; esac; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command has 'case', which the checks can't analyse" "policy: preseed/late_command can't be analysed"
new_case sh03-function "$STATIC"
sub "in-target chage -d 0 root" "f() { true; }; f; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command has a function definition"
new_case sh04-here-document "$STATIC"
sub "in-target chage -d 0 root" "cat <<EOF; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command has a here-document"
new_case sh05-variable-file-name "$STATIC"
sub "in-target chage -d 0 root" "f=/tmp/x; echo x > \"\$f\"; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command redirects '>' to '\$f', a file name the checks can't work out"
new_case sh06-trap "$STATIC"
sub "in-target chage -d 0 root" "trap 'in-target chage -d 2026-01-01 root' EXIT; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command runs 'trap', which the checks can't follow"
new_case sh07-command-eval "$STATIC"
sub "in-target chage -d 0 root" "command eval true; in-target chage -d 0 root"
expect 1 "shell: preseed/late_command runs 'eval', which the checks can't follow"
new_case sh08-preseed-include "$STATIC"
sub "d-i mirror/suite string trixie" "d-i mirror/suite string trixie\nd-i preseed/include string extra.cfg"
expect 1 "shell: preseed/include loads files or scripts the checks never see"
new_case sh09-include-command "$STATIC"
sub "d-i mirror/suite string trixie" "d-i mirror/suite string trixie\nd-i preseed/include_command string echo extra.cfg"
expect 1 "shell: preseed/include_command loads files or scripts the checks never see"
new_case sh10-preseed-run "$STATIC"
sub "d-i mirror/suite string trixie" "d-i mirror/suite string trixie\nd-i preseed/run string extra.sh"
expect 1 "shell: preseed/run loads files or scripts the checks never see"

# Syntax the installer's parser reads differently
new_case s01-indented-comment "$STATIC"
sub "d-i mirror/country string manual" "    # an indented comment\nd-i mirror/country string manual"
expect 1 "is an indented comment, which the installer reads as a setting"
new_case s02-blank-in-continuation "$STATIC"
sub "    set -e; \\" "    set -e; \\\n"
expect 1 "is blank or a comment, which the two parsers join differently"
new_case s03-comment-in-continuation "$STATIC"
sub "    set -e; \\" "    set -e; \\\n# a comment"
expect 1 "is blank or a comment, which the two parsers join differently"
new_case s04-stray-backslash "$STATIC"
sub "sed -i 's/^ -nobackups/-nobackups/'" "sed -i 's/^\\ -nobackups/-nobackups/'"
expect 1 "has a backslash that isn't at the end of the line"
new_case s05-glob "$STATIC"
sub "chmod 0600 /target/etc/ssh/sshd_config.d/10-ozo-test.conf" "chmod 0600 /target/etc/ssh/sshd_config.d/*.conf"
expect 1 "which the installer's parser expands as file names"
new_case s06-duplicate "$STATIC"
sub "d-i mirror/country string manual" "d-i mirror/country string manual\nd-i mirror/country string US"
expect 1 "duplicate: mirror/country is set on line"
new_case s07-crlf "$STATIC"
CR=$(printf '\r')
sub "d-i mirror/country string manual" "d-i mirror/country string manual$CR"
expect 1 "syntax: the file has CRLF line endings"
new_case s08-space-after-backslash "$STATIC"
sub "    set -e; \\" "    set -e; \\ "
expect 1 "has spaces after its final backslash"
new_case s09-backslash-at-eof "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; \\"
expect 1 "ends with a backslash at the end of the file"

# Policy: the password expiry
POLICY_ROOT="policy: account 'root' has a password but preseed/late_command has no top-level 'in-target chage -d 0 root'"
new_case w01-no-chage "$STATIC"
sub "; \\\n    in-target chage -d 0 root" ""
expect 1 "$POLICY_ROOT"
new_case w02-chage-in-installer "$STATIC"
sub "in-target chage -d 0 root" "chage -d 0 root"
expect 1 "$POLICY_ROOT"
new_case w03-chage-or-true "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root || true"
expect 1 "policy: 'in-target chage -d 0 root' is nested in a compound command or joined with &&, || or |"
new_case w04-chage-in-if "$STATIC"
sub "in-target chage -d 0 root" "if false; then in-target chage -d 0 root; fi"
expect 1 "policy: 'in-target chage -d 0 root' is nested"
new_case w05-chage-in-subshell "$STATIC"
sub "in-target chage -d 0 root" "( in-target chage -d 0 root ) || true"
expect 1 "policy: 'in-target chage -d 0 root' is nested"
new_case w06-chage-quoted "$STATIC"
sub "in-target chage -d 0 root" "echo 'in-target chage -d 0 root'"
expect 1 "$POLICY_ROOT"
new_case w07-no-set-e-not-last "$STATIC"
sub "    set -e; \\\n" ""
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w08-set-plus-e "$STATIC"
sub "in-target chage -d 0 root" "set +e; in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w09-wrong-account "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 roots"
expect 1 "$POLICY_ROOT"
new_case w10-user-no-chage "$STATIC"
sub "d-i passwd/make-user boolean false" "d-i passwd/make-user boolean true\nd-i passwd/username string bob\nd-i passwd/user-fullname string Bob\nd-i passwd/user-password password password\nd-i passwd/user-password-again password password"
expect 1 "policy: account 'bob' has a password"
new_case w11-crypted-no-chage "$STATIC"
sub "d-i passwd/root-password password password\nd-i passwd/root-password-again password password" "d-i passwd/root-password-crypted password x"
sub "; \\\n    in-target chage -d 0 root" ""
expect 1 "$POLICY_ROOT"
new_case w12-password-mismatch "$STATIC"
sub "passwd/root-password-again password password" "passwd/root-password-again password pasword"
expect 1 "policy: passwd/root-password and passwd/root-password-again differ"
new_case w13-chpasswd "$STATIC"
sub "in-target chage -d 0 root" "echo root:x | in-target chpasswd; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'chpasswd'"
new_case w14-usermod-p "$STATIC"
sub "in-target chage -d 0 root" "in-target usermod -p x root; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'usermod -p'"
new_case w15-passwd-stdin "$STATIC"
sub "in-target chage -d 0 root" "echo x | in-target passwd --stdin root; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'passwd --stdin'"
new_case w16-useradd-p "$STATIC"
sub "in-target chage -d 0 root" "in-target useradd -p x bob; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'useradd -p'"
new_case w17-comment-hides-chage "$STATIC"
sub "in-target chage -d 0 root" "true # ; in-target chage -d 0 root"
expect 1 "$POLICY_ROOT"
new_case w18-exit-before-chage "$STATIC"
sub "in-target chage -d 0 root" "test -d /target && exit 0; in-target chage -d 0 root"
expect 1 "policy: 'exit 0' comes before 'in-target chage -d 0 root' and could end preseed/late_command before it"
new_case w19-set-plus-e-in-group "$STATIC"
sub "in-target chage -d 0 root" "{ set +e; }; in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w20-substitution-then-set-plus-e "$STATIC"
# The $ and quotes are preseed text, not shell expansions
# shellcheck disable=SC2016
sub "in-target chage -d 0 root" 'x=$(date); set +e; echo "$x"; in-target chage -d 0 root; in-target true'
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w21-chage-in-if-after-substitution "$STATIC"
# shellcheck disable=SC2016
sub "in-target chage -d 0 root" 'if false; then x=$(date); echo "$x"; in-target chage -d 0 root; fi'
expect 1 "policy: 'in-target chage -d 0 root' is nested"
new_case w22-passwd-d-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target passwd -d root"
expect 1 "policy: 'in-target passwd -d root' runs after 'in-target chage -d 0 root'" "policy: preseed/late_command sets a password with 'passwd -d'"
new_case w23-chage-reset-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target chage -d 2026-01-01 root"
expect 1 "policy: 'in-target chage -d 2026-01-01 root' runs after 'in-target chage -d 0 root'"
new_case w24-full-path-chpasswd-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; echo root:x | in-target /usr/sbin/chpasswd"
expect 1 "policy: 'in-target /usr/sbin/chpasswd' runs after 'in-target chage -d 0 root'" "policy: preseed/late_command sets a password with 'chpasswd'"
new_case w25-usermod-attached-p "$STATIC"
sub "in-target chage -d 0 root" "in-target usermod -px root; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'usermod -px'"
new_case w26-set-plus-o-errexit "$STATIC"
sub "in-target chage -d 0 root" "set +o errexit; in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w27-user-password-mismatch "$STATIC"
sub "d-i passwd/make-user boolean false" "d-i passwd/make-user boolean true\nd-i passwd/username string bob\nd-i passwd/user-fullname string Bob\nd-i passwd/user-password password password\nd-i passwd/user-password-again password pasword"
expect 1 "policy: passwd/user-password and passwd/user-password-again differ"
new_case w28-no-again "$STATIC"
sub "d-i passwd/root-password-again password password\n" ""
expect 1 "policy: passwd/root-password and passwd/root-password-again differ"
new_case w29-passwd-in-script-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target sh -c 'passwd -l root'"
expect 1 "policy: 'in-target sh -c passwd -l root' runs after 'in-target chage -d 0 root'"
new_case w30-exec-before-chage "$STATIC"
sub "in-target chage -d 0 root" "test -d /target || exec true; in-target chage -d 0 root"
expect 1 "policy: 'exec true' comes before 'in-target chage -d 0 root' and could end preseed/late_command before it"
new_case w31-return-before-chage "$STATIC"
sub "in-target chage -d 0 root" "test -d /target || return 0; in-target chage -d 0 root"
expect 1 "policy: 'return 0' comes before 'in-target chage -d 0 root' and could end preseed/late_command before it"
new_case w32-chgpasswd-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; echo g:x | in-target chgpasswd"
expect 1 "policy: 'in-target chgpasswd' runs after 'in-target chage -d 0 root'"
new_case w33-newusers-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target newusers /tmp/users"
expect 1 "policy: 'in-target newusers /tmp/users' runs after 'in-target chage -d 0 root'" "policy: preseed/late_command sets a password with 'newusers'"
new_case w34-usermod-unlock-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target usermod -U root"
expect 1 "policy: 'in-target usermod -U root' runs after 'in-target chage -d 0 root'" "policy: preseed/late_command sets a password with 'usermod -U'"
new_case w35-usermod-unlock-before "$STATIC"
sub "in-target chage -d 0 root" "in-target usermod -U root; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'usermod -U'"
new_case w36-passwd-unlock-before "$STATIC"
sub "in-target chage -d 0 root" "in-target passwd -u root; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'passwd -u'"
new_case w37-useradd-password-equals "$STATIC"
sub "in-target chage -d 0 root" "in-target useradd --password=x bob; in-target chage -d 0 root"
expect 1 "policy: preseed/late_command sets a password with 'useradd --password=x'"
new_case w38-xargs-chage-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; echo root | in-target xargs chage -d 2026-01-01"
expect 1 "policy: 'in-target xargs chage -d 2026-01-01' runs after 'in-target chage -d 0 root'"
new_case w39-timeout-chage-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target timeout 5 chage -d 2026-01-01 root"
expect 1 "policy: 'in-target timeout 5 chage -d 2026-01-01 root' runs after 'in-target chage -d 0 root'"
new_case w40-setsid-usermod-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target setsid usermod -L root"
expect 1 "policy: 'in-target setsid usermod -L root' runs after 'in-target chage -d 0 root'"
new_case w41-runuser-chage-after "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target runuser -u root -- chage -d 2026-01-01 root"
expect 1 "policy: 'in-target runuser -u root -- chage -d 2026-01-01 root' runs after 'in-target chage -d 0 root'"
new_case w42-command-set-plus-e "$STATIC"
sub "in-target chage -d 0 root" "command set +e; in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"
new_case w43-set-dashdash-e "$STATIC"
sub "    set -e; \\" "    set -- -e; \\"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target true"
expect 1 "policy: 'in-target chage -d 0 root' isn't the last command and 'set -e' isn't in effect before it"

# HTTPS
new_case h01-http-mirror "$STATIC"
sub "mirror/protocol string https" "mirror/protocol string http"
expect 1 "https: mirror/protocol is 'http', not 'https'"
new_case h02-http-repository "$STATIC"
sub "d-i apt-setup/cdrom/set-first boolean false" "d-i apt-setup/cdrom/set-first boolean false\nd-i apt-setup/local0/repository string http://example.org/debian trixie main"
expect 1 "https: apt-setup/local0/repository"
new_case h03-no-https-host "$STATIC"
sub "d-i mirror/https/hostname string deb.debian.org\n" ""
expect 1 "https: mirror/protocol is https but mirror/https/hostname is not set"
new_case h04-ftp-value "$STATIC"
sub "d-i mirror/https/proxy string" "d-i mirror/https/proxy string ftp://example.org"
expect 1 "https: mirror/https/proxy (line"

# Network: header, boot lines and static values
new_case n01-header-url-wrong "$STATIC"
sub "# URL         : https://repositories.onezeroone.dev/preseed/static-server.cfg" "# URL         : https://repositories.onezeroone.dev/ks/static-server.cfg"
expect 1 "network: header URL is 'https://repositories.onezeroone.dev/ks/"
new_case n02-boot-ip-differs "$STATIC"
sub "netcfg/get_ipaddress=192.0.2.4" "netcfg/get_ipaddress=192.0.2.5"
expect 1 "network: boot line has netcfg/get_ipaddress='192.0.2.5' before '---', expected '192.0.2.4'"
new_case n03-boot-no-static "$STATIC"
sub "url=https://repositories.onezeroone.dev/preseed/static-server.cfg netcfg/disable_autoconfig=true" "url=https://repositories.onezeroone.dev/preseed/static-server.cfg"
expect 1 "network: boot line has netcfg/disable_autoconfig=None before '---', expected 'true'"
new_case n04-boot-after-dashes "$STATIC"
sub "vga=788 auto=true priority=critical url=https://repositories.onezeroone.dev/preseed/static-server.cfg" "vga=788 --- auto=true priority=critical url=https://repositories.onezeroone.dev/preseed/static-server.cfg"
expect 1 "network: boot line has auto=None before '---', expected 'true'"
new_case n05-boot-no-priority "$STATIC"
sub "#        auto=true priority=critical url=" "#        auto=true url="
expect 1 "network: boot line has priority=None before '---', expected 'critical'"
new_case n06-gateway-outside "$STATIC"
sub "d-i netcfg/get_gateway string 192.0.2.1" "d-i netcfg/get_gateway string 198.51.100.1"
expect 1 "network: gateway 198.51.100.1 is outside 192.0.2.0/24"
new_case n07-header-ip-differs "$STATIC"
sub "# IP          : 192.0.2.4" "# IP          : 192.0.2.3"
expect 1 "network: header IP is '192.0.2.3"
new_case n08-no-confirm-static "$STATIC"
sub "d-i netcfg/confirm_static boolean true\n" ""
expect 1 "network: netcfg/disable_autoconfig is true but netcfg/confirm_static isn't true"
new_case n09-no-nameserver "$STATIC"
sub "d-i netcfg/get_nameservers string 1.1.1.1\n" ""
expect 1 "network: netcfg/disable_autoconfig is true but netcfg/get_nameservers is not set"
new_case n10-bad-address "$STATIC"
sub "d-i netcfg/get_ipaddress string 192.0.2.4" "d-i netcfg/get_ipaddress string 192.0.2.400"
expect 1 "network: bad static address setting"
new_case n11-header-gateway-differs "$STATIC"
sub "# GATEWAY     : 192.0.2.1" "# GATEWAY     : 192.0.2.2"
expect 1 "network: header GATEWAY is '192.0.2.2"
new_case n12-header-nameserver-differs "$STATIC"
sub "# NAMESERVER  : 1.1.1.1" "# NAMESERVER  : 9.9.9.9"
expect 1 "network: header NAMESERVER is '9.9.9.9' but netcfg/get_nameservers is '1.1.1.1'"
new_case n13-boot-gateway-differs "$STATIC"
sub "netcfg/get_gateway=192.0.2.1 " "netcfg/get_gateway=192.0.2.2 "
expect 1 "network: boot line has netcfg/get_gateway='192.0.2.2' before '---', expected '192.0.2.1'"
new_case n14-boot-nameserver-differs "$STATIC"
sub "netcfg/get_nameservers=1.1.1.1 " "netcfg/get_nameservers=9.9.9.9 "
expect 1 "network: boot line has netcfg/get_nameservers='9.9.9.9' before '---', expected '1.1.1.1'"
new_case n15-no-boot-line "$STATIC"
sub_all "url=https://repositories.onezeroone.dev/preseed/static-server.cfg netcfg" "netcfg"
expect 1 "network: the header has no boot line with 'url='"

# Disk target and guard
new_case d01-no-disk "$STATIC"
sub "d-i partman-auto/disk string /dev/sda\n" ""
expect 1 "disk: partman-auto/disk is '', expected exactly one disk"
new_case d02-two-disks "$STATIC"
sub "partman-auto/disk string /dev/sda" "partman-auto/disk string /dev/sda /dev/sdb"
expect 1 "disk: partman-auto/disk is '/dev/sda /dev/sdb', expected exactly one disk"
new_case d03-bootdev-differs "$STATIC"
sub "grub-installer/bootdev string /dev/sda" "grub-installer/bootdev string /dev/sdb"
expect 1 "disk: grub-installer/bootdev is '/dev/sdb' but partman-auto/disk is '/dev/sda'"
new_case d04-no-guard "$STATIC"
sub "/sys/block/sda/size" "/sys/block/sdb/size"
expect 1 "disk: partman/early_command doesn't check /sys/block/sda/size"
new_case d05-guard-threshold "$STATIC"
sub "-ge 75497472" "-ge 7549747"
expect 1 "disk: the guard in partman/early_command doesn't stop for a /dev/sda one sector under 36 GiB"
new_case d06-guard-no-wait "$STATIC"
sub "        while sleep 3600; do :; done; \\\n" ""
expect 1 "disk: the guard in partman/early_command doesn't stop for a missing /dev/sda (exit 1, waited: False)"
new_case d07-guard-missing-disk-passes "$STATIC"
sub "|| size=0" "|| size=99999999999"
expect 1 "disk: the guard in partman/early_command doesn't stop for a missing /dev/sda"
new_case d08-guard-stops-good-disk "$STATIC"
sub "-ge 75497472" "-ge 85497472"
expect 1 "disk: the guard in partman/early_command stops for a 36 GiB /dev/sda"
new_case d09-debconf-set "$STATIC"
sub "    size=\$(cat" "    debconf-set partman-auto/disk /dev/sdb; \\\n    size=\$(cat"
expect 1 "disk: partman/early_command runs debconf-set or debconf-set-selections and names partman-auto/disk"
new_case d10-header-disk-differs "$STATIC"
sub "# OS disk     : /dev/sda," "# OS disk     : /dev/sdb,"
expect 1 "disk: header OS disk is /dev/sdb but partman-auto/disk is /dev/sda"
new_case d11-no-method-two-disks "$STATIC"
sub "d-i partman-auto/method string lvm\n" ""
sub "partman-auto/disk string /dev/sda" "partman-auto/disk string /dev/sda /dev/sdb"
expect 1 "disk: partman-auto/method is not set, so the checks can't confirm which disk is partitioned"
new_case d12-guard-busy-wait "$STATIC"
sub "while sleep 3600; do :; done;" "while :; do :; done;"
expect 1 "disk: the guard in partman/early_command didn't finish within 10 s for a missing /dev/sda"
new_case d13-guard-unknown-command "$STATIC"
sub "        exit 1; \\\n    fi" "        exit 1; \\\n    fi; \\\n    id -u"
expect 1 "disk: the guard in partman/early_command uses a command the test doesn't provide (exit 127) for a 36 GiB /dev/sda"
new_case d14-header-os-disk-malformed "$STATIC"
sub "# OS disk     : /dev/sda, at least 36 GiB" "# OS disk     : /dev/sda"
expect 1 "disk: header 'OS disk' is '/dev/sda"
new_case d15-guard-absolute-path "$STATIC"
sub "    size=\$(cat" "    /usr/bin/id -u > /dev/null; \\\n    size=\$(cat"
expect 1 "disk: the guard in partman/early_command runs '/usr/bin/id' by its path"
new_case d16-guard-path-in-substitution "$STATIC"
# The $ is preseed text, not a shell expansion
# shellcheck disable=SC2016
sub "    size=\$(cat" '    test "$(/usr/bin/id -u)" = 0 || true; \\n    size=$(cat'
expect 1 "disk: the guard in partman/early_command runs '/usr/bin/id' by its path"
new_case d17-guard-masked-127 "$STATIC"
sub "    size=\$(cat" "    nosuchcmd || true; \\\n    size=\$(cat"
expect 1 "disk: the guard in partman/early_command uses a command the test doesn't provide ('nosuchcmd') for a 36 GiB /dev/sda, and hides its exit 127"
new_case d18-debconf-set-selections-early "$STATIC"
sub "d-i partman/early_command string \\" "d-i preseed/early_command string echo 'd-i partman-auto/disk string /dev/sdb' | debconf-set-selections\nd-i partman/early_command string \\"
expect 1 "disk: preseed/early_command runs debconf-set or debconf-set-selections and names partman-auto/disk"
new_case d19-debconf-set-quoted "$STATIC"
sub "    size=\$(cat" "    debconf-set \"partman-auto/disk\" /dev/sdb; \\\n    size=\$(cat"
expect 1 "disk: partman/early_command runs debconf-set or debconf-set-selections and names partman-auto/disk"
# A guard that also reads /dev/sdb must stop for a second big disk, and only for one
new_case d20-guard-ignores-second-disk "$STATIC"
sub "    fi\n\n### Packages" "    fi; \\\n    twin=\$(cat /sys/block/sdb/size 2>/dev/null) || twin=0; \\\n    if test \"\$twin\" -ge 99999999999 2>/dev/null; then \\\n        while sleep 3600; do :; done; \\\n        exit 1; \\\n    fi\n\n### Packages"
expect 1 "disk: the guard in partman/early_command doesn't stop for a 36 GiB /dev/sda and a 36 GiB /dev/sdb"
new_case d21-guard-stops-small-second-disk "$STATIC"
sub "    fi\n\n### Packages" "    fi; \\\n    twin=\$(cat /sys/block/sdb/size 2>/dev/null) || twin=0; \\\n    if test \"\$twin\" -ge 1 2>/dev/null; then \\\n        while sleep 3600; do :; done; \\\n        exit 1; \\\n    fi\n\n### Packages"
expect 1 "disk: the guard in partman/early_command stops for a 36 GiB /dev/sda and a 10 GiB /dev/sdb"
new_case p14-guard-checks-second-disk "$STATIC"
sub "    fi\n\n### Packages" "    fi; \\\n    twin=\$(cat /sys/block/sdb/size 2>/dev/null) || twin=0; \\\n    if test \"\$twin\" -ge 75497472 2>/dev/null; then \\\n        while sleep 3600; do :; done; \\\n        exit 1; \\\n    fi\n\n### Packages"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
# guided_size: a number must be at least the logical volumes' total, and readable
new_case l01-guided-size-too-small "$STATIC"
sub "guided_size string 36 GB" "guided_size string 30 GB"
expect 1 "lvm: partman-auto-lvm/guided_size is 30 GB but the recipe's logical volumes need 35000 MB"
new_case l02-volume-grows-past-size "$STATIC"
sub "4000 4000 4000 linux-swap" "5001 5001 5001 linux-swap"
expect 1 "lvm: partman-auto-lvm/guided_size is 36 GB but the recipe's logical volumes need 36001 MB"
new_case l03-guided-size-unreadable "$STATIC"
sub "guided_size string 36 GB" "guided_size string 40 GiB"
expect 1 "lvm: partman-auto-lvm/guided_size is '40 GiB', which the checks can't read"
new_case l04-guided-size-kilobytes "$STATIC"
sub "guided_size string 36 GB" "guided_size string 34999999 kB"
expect 1 "lvm: partman-auto-lvm/guided_size is 34999999 kB but the recipe's logical volumes need 35000 MB"
# A size that fills the volume group gives the last volume all the free space (the swap bug found on 2026-12-09)
FILLS="so the last logical volume takes all the free space, whatever its maximum"
new_case l05-guided-size-max "$STATIC"
sub "guided_size string 36 GB" "guided_size string max"
expect 1 "lvm: partman-auto-lvm/guided_size is 'max', $FILLS"
new_case l06-guided-size-missing "$STATIC"
sub "d-i partman-auto-lvm/guided_size string 36 GB\n" ""
expect 1 "lvm: partman-auto-lvm/guided_size is '', $FILLS"
new_case l07-guided-size-100-percent "$STATIC"
sub "guided_size string 36 GB" "guided_size string 100%"
expect 1 "lvm: partman-auto-lvm/guided_size is '100%', $FILLS"
new_case p15-guided-size-fits "$STATIC"
sub "guided_size string 36 GB" "guided_size string 37 GB"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p16-guided-size-equal "$STATIC"
sub "guided_size string 36 GB" "guided_size string 35 GB"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p17-guided-size-terabytes "$STATIC"
sub "guided_size string 36 GB" "guided_size string 0.035 TB"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p18-guided-size-without-lvm "$STATIC"
sub "partman-auto/method string lvm" "partman-auto/method string regular"
sub "guided_size string 36 GB" "guided_size string 1 GB"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p19-guided-size-max-unbounded "$STATIC"
sub "guided_size string 36 GB" "guided_size string max"
sub "4000 4000 4000 linux-swap" "4000 4000 -1 linux-swap"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p20-guided-size-percent "$STATIC"
sub "guided_size string 36 GB" "guided_size string 99%"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

# SSH
new_case ssh01-password-yes "$STATIC"
sub "echo 'PasswordAuthentication no'" "echo 'PasswordAuthentication yes'"
expect 1 "ssh: the drop-in sets PasswordAuthentication to 'yes', expected no"
new_case ssh02-no-kbd "$STATIC"
sub "        echo 'KbdInteractiveAuthentication no'; \\\n" ""
expect 1 "ssh: the drop-in sets KbdInteractiveAuthentication to None, expected no"
new_case ssh03-root-yes "$STATIC"
sub "echo 'PermitRootLogin prohibit-password'" "echo 'PermitRootLogin yes'"
expect 1 "ssh: the drop-in sets PermitRootLogin to 'yes', expected prohibit-password or without-password or no"
new_case ssh04-first-wins "$STATIC"
sub "echo 'PermitRootLogin prohibit-password'" "echo 'PasswordAuthentication yes'; \\\n        echo 'PermitRootLogin prohibit-password'"
expect 1 "ssh: the drop-in sets PasswordAuthentication to 'yes', expected no"
new_case ssh05-debconf-password "$STATIC"
sub "openssh-server/password-authentication boolean false" "openssh-server/password-authentication boolean true"
expect 1 "ssh: openssh-server/password-authentication is 'true', expected 'false'"
new_case ssh06-no-dropin "$STATIC"
sub "} > /target/etc/ssh/sshd_config.d/10-ozo-test.conf" "} > /target/etc/ssh/sshd_config"
expect 1 "ssh: preseed/late_command writes no /target/etc/ssh/sshd_config.d/*.conf drop-in with echo"
new_case ssh07-debconf-root "$STATIC"
sub "openssh-server/permit-root-login boolean true" "openssh-server/permit-root-login boolean false"
expect 1 "ssh: openssh-server/permit-root-login is 'false', expected 'true'"
new_case ssh08-challenge-response "$STATIC"
sub "        echo 'PermitRootLogin prohibit-password'; \\\n" "        echo 'ChallengeResponseAuthentication yes'; \\\n        echo 'PermitRootLogin prohibit-password'; \\\n"
expect 1 "ssh: the drop-in sets KbdInteractiveAuthentication to 'yes', expected no"
new_case ssh09-match-block "$STATIC"
sub "        echo 'KbdInteractiveAuthentication no'; \\\n" "        echo 'KbdInteractiveAuthentication no'; \\\n        echo 'Match User root'; \\\n        echo 'PasswordAuthentication yes'; \\\n"
expect 1 "ssh: 10-ozo-test.conf has 'Match User root'; the checks don't evaluate Match or Include"
new_case ssh10-sed-after "$STATIC"
sub "    sed -i 's/^ -nobackups" "    sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /target/etc/ssh/sshd_config.d/10-ozo-test.conf; \\\n    sed -i 's/^ -nobackups"
expect 1 "config: preseed/late_command runs 'sed -i"
new_case ssh11-printf-drop-in "$STATIC"
sub "    sed -i 's/^ -nobackups" "    printf 'PasswordAuthentication yes' > /target/etc/ssh/sshd_config.d/00-x.conf; \\\n    sed -i 's/^ -nobackups"
expect 1 "config: preseed/late_command writes /target/etc/ssh/sshd_config.d/00-x.conf with '>' in a form the checks don't read"
new_case ssh12-echo-main-config "$STATIC"
sub "} > /target/etc/ssh/sshd_config.d/10-ozo-test.conf" "} > /target/etc/ssh/sshd_config"
expect 1 "config: preseed/late_command writes /target/etc/ssh/sshd_config with '>'"
new_case ssh13-no-task-password-on "$STATIC"
sub "tasksel/first multiselect ssh-server" "tasksel/first multiselect standard"
sub "openssh-server/password-authentication boolean false" "openssh-server/password-authentication boolean true"
expect 1 "ssh: openssh-server/password-authentication is 'true', expected 'false'"
new_case ssh14-equals-form "$STATIC"
sub "echo 'PermitRootLogin prohibit-password'" "echo 'PasswordAuthentication=yes'; \\\n        echo 'PermitRootLogin prohibit-password'"
expect 1 "ssh: the drop-in sets PasswordAuthentication to 'yes', expected no"
new_case ssh15-world-writable "$STATIC"
sub "chmod 0600 /target/etc/ssh" "chmod 0666 /target/etc/ssh"
expect 1 "config: preseed/late_command runs 'chmod 0666"
new_case ssh16-include "$STATIC"
sub "        echo 'KbdInteractiveAuthentication no'; \\\n" "        echo 'KbdInteractiveAuthentication no'; \\\n        echo 'Include /etc/ssh/extra.conf'; \\\n"
expect 1 "ssh: 10-ozo-test.conf has 'Include /etc/ssh/extra.conf'; the checks don't evaluate Match or Include"
new_case ssh17-double-slash-drop-in "$STATIC"
sub "    sed -i 's/^ -nobackups" "    echo 'PasswordAuthentication yes' > /target/etc//ssh/sshd_config.d/00-x.conf; \\\n    sed -i 's/^ -nobackups"
expect 1 "ssh: the drop-in sets PasswordAuthentication to 'yes', expected no"
new_case ssh18-double-slash-sed "$STATIC"
sub "    sed -i 's/^ -nobackups" "    sed -i 's/no/yes/' /target/etc//ssh/sshd_config.d/10-ozo-test.conf; \\\n    sed -i 's/^ -nobackups"
expect 1 "on /target/etc//ssh/sshd_config.d/10-ozo-test.conf; only the echo writes the checks read"
# Password logins over SSH are an opt-in by file name; a locked root isn't enough (ssh20-ssh22), and an opted-in file's drop-ins are still checked (ssh23-ssh24)
LOCKED_OLD="d-i passwd/root-login boolean true
d-i passwd/root-password password password
d-i passwd/root-password-again password password
d-i passwd/make-user boolean false"
LOCKED_NEW="d-i passwd/root-login boolean false\nd-i passwd/make-user boolean true\nd-i passwd/username string user\nd-i passwd/user-password password password\nd-i passwd/user-password-again password password"
new_case ssh20-locked-not-opted-in "$GUEST" other.cfg
sub_all "preseed/ozo-debian-13-guest.cfg" "preseed/other.cfg"
expect 1 "FAIL: ssh: openssh-server/password-authentication is 'true', expected 'false'" "FAIL: ssh: preseed/late_command writes no /target/etc/ssh/sshd_config.d/*.conf drop-in with echo"
new_case ssh21-locked-no-dropin "$STATIC"
sub "$LOCKED_OLD" "$LOCKED_NEW"
sub "in-target chage -d 0 root" "in-target chage -d 0 user"
sub "} > /target/etc/ssh/sshd_config.d/10-ozo-test.conf" "} > /target/root/10-ozo-test.conf"
sub "chmod 0600 /target/etc/ssh/sshd_config.d/10-ozo-test.conf" "true"
expect 1 "FAIL: ssh: preseed/late_command writes no /target/etc/ssh/sshd_config.d/*.conf drop-in with echo"
new_case ssh22-locked-password-yes "$STATIC"
sub "$LOCKED_OLD" "$LOCKED_NEW"
sub "in-target chage -d 0 root" "in-target chage -d 0 user"
sub "echo 'PasswordAuthentication no'" "echo 'PasswordAuthentication yes'"
expect 1 "FAIL: ssh: the drop-in sets PasswordAuthentication to 'yes', expected no"
new_case ssh23-guest-empty-passwords "$GUEST"
sub "    in-target chage -d 0 user" "    echo 'PermitEmptyPasswords yes' > /target/etc/ssh/sshd_config.d/10-x.conf; \\\n    in-target chage -d 0 user"
expect 1 "FAIL: ssh: the drop-in sets PermitEmptyPasswords to 'yes', expected no"
new_case ssh24-guest-drop-in-root-yes "$GUEST"
sub "    in-target chage -d 0 user" "    echo 'PermitRootLogin yes' > /target/etc/ssh/sshd_config.d/10-x.conf; \\\n    in-target chage -d 0 user"
expect 1 "FAIL: ssh: the drop-in sets PermitRootLogin to 'yes', expected prohibit-password or without-password or no"
new_case ssh25-empty-passwords "$STATIC"
sub "        echo 'KbdInteractiveAuthentication no'; \\\n" "        echo 'KbdInteractiveAuthentication no'; \\\n        echo 'PermitEmptyPasswords yes'; \\\n"
expect 1 "FAIL: ssh: the drop-in sets PermitEmptyPasswords to 'yes', expected no"
new_case p21-locked-key-only "$STATIC"
sub "$LOCKED_OLD" "$LOCKED_NEW"
sub "in-target chage -d 0 root" "in-target chage -d 0 user"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

# Automatic updates
new_case u01-reboot-true "$STATIC"
sub "Unattended-Upgrade::Automatic-Reboot \"false\";" "Unattended-Upgrade::Automatic-Reboot \"true\";"
expect 1 "updates: preseed/late_command (line" "updates: Unattended-Upgrade::Automatic-Reboot is 'true', expected \"false\""
new_case u02-reboot-unset "$STATIC"
sub "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n" ""
expect 1 "updates: Unattended-Upgrade::Automatic-Reboot is None, expected \"false\""
new_case u03-no-updates-suite "$STATIC"
sub "        echo '    \"origin=Debian,codename=trixie-updates\";'; \\\n" ""
expect 1 "updates: no Unattended-Upgrade::Origins-Pattern covers origin=Debian,codename=trixie-updates"
new_case u04-wrong-codename "$STATIC"
sub "codename=trixie-security,label" "codename=bookworm-security,label"
expect 1 "updates: no Unattended-Upgrade::Origins-Pattern covers origin=Debian,codename=trixie-security"
new_case u05-periodic-off "$STATIC"
sub "APT::Periodic::Unattended-Upgrade \"1\";" "APT::Periodic::Unattended-Upgrade \"0\";"
expect 1 "updates: APT::Periodic::Unattended-Upgrade is '0' in the late_command APT files"
new_case u06-not-installed "$STATIC"
sub "pkgsel/update-policy select unattended-upgrades" "pkgsel/update-policy select none"
expect 1 "updates: pkgsel/update-policy is 'none' and pkgsel/include lacks unattended-upgrades"
new_case u07-read-too-early "$STATIC"
sub "/target/etc/apt/apt.conf.d/52ozo-test-unattended-upgrades" "/target/etc/apt/apt.conf.d/10ozo-test-unattended-upgrades"
expect 1 "updates: Unattended-Upgrade::Automatic-Reboot is set in 10ozo-test-unattended-upgrades, which APT reads before 50unattended-upgrades"
new_case u08-debconf-off "$STATIC"
sub "unattended-upgrades/enable_auto_updates boolean true" "unattended-upgrades/enable_auto_updates boolean false"
expect 1 "updates: unattended-upgrades/enable_auto_updates is false"
new_case u09-no-apt-file "$STATIC"
sub "} > /target/etc/apt/apt.conf.d/52ozo-test-unattended-upgrades" "} > /target/root/52ozo-test-unattended-upgrades"
expect 1 "updates: preseed/late_command writes no /target/etc/apt/apt.conf.d/ file with echo"
new_case u10-lower-case-reboot-on "$STATIC"
sub "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n" "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n        echo 'unattended-upgrade::automatic-reboot \"on\";'; \\\n"
expect 1 "updates: preseed/late_command (line" "updates: Unattended-Upgrade::Automatic-Reboot is 'on', expected \"false\""
new_case u11-lower-case-periodic-off "$STATIC"
sub "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n" "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n        echo 'apt::periodic::unattended-upgrade \"0\";'; \\\n"
expect 1 "updates: APT::Periodic::Unattended-Upgrade is '0' in the late_command APT files"
new_case u12-update-lists-off "$STATIC"
sub "Update-Package-Lists \"1\"" "Update-Package-Lists \"0\""
expect 1 "updates: APT::Periodic::Update-Package-Lists is '0' in the late_command APT files"
new_case u13-printf-apt-file "$STATIC"
sub "    sed -i 's/^ -nobackups" "    printf 'APT::Periodic::Unattended-Upgrade \"0\";' > /target/etc/apt/apt.conf.d/99x; \\\n    sed -i 's/^ -nobackups"
expect 1 "config: preseed/late_command writes /target/etc/apt/apt.conf.d/99x with '>' in a form the checks don't read"
new_case u14-remove-apt-file "$STATIC"
sub "    sed -i 's/^ -nobackups" "    rm /target/etc/apt/apt.conf.d/52ozo-test-unattended-upgrades; \\\n    sed -i 's/^ -nobackups"
expect 1 "config: preseed/late_command runs 'rm /target/etc/apt/apt.conf.d/"
new_case u15-blacklist "$STATIC"
sub "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n" "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n        echo 'Unattended-Upgrade::Package-Blacklist { \".\"; };'; \\\n"
expect 1 "updates: 52ozo-test-unattended-upgrades has 'Unattended-Upgrade::Package-Blacklist"
new_case u16-unknown-key "$STATIC"
sub "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n" "        echo 'Unattended-Upgrade::Automatic-Reboot \"false\";'; \\\n        echo 'APT::Periodic::Enable \"0\";'; \\\n"
expect 1 "updates: 52ozo-test-unattended-upgrades sets APT::Periodic::Enable, which the checks don't know"
new_case u17-pattern-wrong-label "$STATIC"
sub "codename=trixie-updates\";" "codename=trixie-updates,label=Nope\";"
expect 1 "updates: no Unattended-Upgrade::Origins-Pattern covers origin=Debian,codename=trixie-updates"
new_case u18-pattern-extra-field "$STATIC"
sub "codename=trixie-updates\";" "codename=trixie-updates,archive=stable\";"
expect 1 "updates: no Unattended-Upgrade::Origins-Pattern covers origin=Debian,codename=trixie-updates"
new_case u19-main-apt-conf "$STATIC"
sub "    sed -i 's/^ -nobackups" "    echo 'APT::Periodic::Unattended-Upgrade \"0\";' > /target/etc/apt/apt.conf; \\\n    sed -i 's/^ -nobackups"
expect 1 "config: preseed/late_command writes /target/etc/apt/apt.conf with '>' in a form the checks don't read"
new_case u20-disable-timer "$STATIC"
sub "    sed -i 's/^ -nobackups" "    in-target systemctl disable apt-daily-upgrade.timer; \\\n    sed -i 's/^ -nobackups"
expect 1 "updates: preseed/late_command runs 'in-target systemctl disable apt-daily-upgrade.timer', which names 'apt-daily-upgrade.timer'"
new_case u21-mask-service "$STATIC"
sub "    sed -i 's/^ -nobackups" "    in-target systemctl mask unattended-upgrades.service; \\\n    sed -i 's/^ -nobackups"
expect 1 "updates: preseed/late_command runs 'in-target systemctl mask unattended-upgrades.service'"
new_case u22-purge-package "$STATIC"
sub "    sed -i 's/^ -nobackups" "    in-target apt-get -y purge unattended-upgrades; \\\n    sed -i 's/^ -nobackups"
expect 1 "updates: preseed/late_command runs 'in-target apt-get -y purge unattended-upgrades'"
new_case p04-updates-in-include "$STATIC"
sub "pkgsel/update-policy select unattended-upgrades" "pkgsel/update-policy select none"
sub "bash-completion" "bash-completion unattended-upgrades"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

# Firewall commands
new_case fw01-firewall-cmd "$STATIC"
sub "in-target firewall-offline-cmd --remove-service=dhcpv6-client" "in-target firewall-cmd --remove-service=dhcpv6-client"
expect 1 "firewall: 'firewall-cmd' in preseed/late_command"
new_case fw02-permanent "$STATIC"
sub "firewall-offline-cmd --remove-service" "firewall-offline-cmd --permanent --remove-service"
expect 1 "firewall: 'firewall-offline-cmd --permanent' in preseed/late_command (no such option)"
new_case fw03-not-in-target "$STATIC"
sub "in-target firewall-offline-cmd" "firewall-offline-cmd"
expect 1 "firewall: 'firewall-offline-cmd' in preseed/late_command runs in the installer"
new_case fw04-firewall-cmd-early "$STATIC"
sub "d-i partman/early_command string \\" "d-i preseed/early_command string firewall-cmd --reload\nd-i partman/early_command string \\"
expect 1 "firewall: 'firewall-cmd' in preseed/early_command"

# Copies that must still pass
new_case p01-chage-last-no-set-e "$STATIC"
sub "    set -e; \\\n" ""
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p02-set-e-then-command "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target true"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p03-chroot-target "$STATIC"
sub "in-target chage -d 0 root" "chroot /target chage -d 0 root"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p05-set-o-errexit "$STATIC"
sub "set -e;" "set -o errexit;"
sub "in-target chage -d 0 root" "in-target chage -d 0 root; in-target true"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p06-boot-line-long-names "$STATIC"
sub_all "auto=true priority=critical url=" "auto-install/enable=true debconf/priority=critical preseed/url="
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p07-without-password-alias "$STATIC"
sub "echo 'PermitRootLogin prohibit-password'" "echo 'PermitRootLogin without-password'"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p08-guard-sandboxed "$STATIC"
# The guard stops itself early, letting a missing disk through, if it can write /etc (it runs as root) or find python3 (its PATH isn't minimal); the $ is preseed text
# shellcheck disable=SC2016
sub "    size=\$(cat" "    if test -w /etc || command -v python3 >/dev/null; then exit 0; fi; \\\n    size=\$(cat"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

new_case p09-chage-d0 "$STATIC"
sub "in-target chage -d 0 root" "in-target chage -d0 root"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
new_case p10-chage-lastday "$STATIC"
sub "in-target chage -d 0 root" "in-target chage --lastday 0 root"
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."

# Host name (D10): forced with netcfg/hostname, and on the boot line, because the installer asks for it before it fetches the file
new_case r10-hostname-not-on-boot-line "$STATIC"
sub_all " netcfg/hostname=server01" ""
expect 1 "network: boot line has netcfg/hostname=None before '---', expected 'server01'"
new_case r12-get-hostname-differs "$STATIC"
sub "d-i netcfg/get_hostname string server01" "d-i netcfg/get_hostname string debian"
expect 1 "network: netcfg/get_hostname is 'debian' but netcfg/hostname forces 'server01'"
new_case r13-header-hostname-differs "$STATIC"
sub "# Hostname    : server01" "# Hostname    : debian"
expect 1 "network: header Hostname is 'debian (no domain)' but netcfg/hostname is 'server01'"
# ZFS from contrib with DKMS: kernel headers, the contrib component and the ARC cap
new_case z01-zfs-no-headers "$STATIC"
sub " linux-headers-amd64 zfs-dkms" " zfs-dkms"
expect 1 "zfs: pkgsel/include has zfs-dkms but not linux-headers-amd64"
new_case z02-zfs-no-contrib "$STATIC"
sub "d-i apt-setup/contrib boolean true" "d-i apt-setup/contrib boolean false"
expect 1 "zfs: pkgsel/include has zfs-dkms, which is in contrib, but apt-setup/contrib is 'false'"
new_case z03-zfs-no-arc-cap "$STATIC"
sub "        echo 'options zfs zfs_arc_max=536870912'; \\\n" ""
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'"
new_case z04-zfs-arc-zero "$STATIC"
sub "zfs_arc_max=536870912" "zfs_arc_max=0"
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'"
new_case z05-zfs-cap-in-other-file "$STATIC"
sub "} > /target/etc/modprobe.d/zfs.conf" "} > /target/etc/modprobe.d/other.conf"
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'"
new_case z06-zfsutils-only-no-headers "$STATIC"
sub " linux-headers-amd64 zfs-dkms zfsutils-linux" " zfsutils-linux"
expect 1 "zfs: pkgsel/include has zfsutils-linux but not linux-headers-amd64"
new_case z07-zfs-arc-zero-appended "$STATIC"
sub "    } > /target/etc/modprobe.d/zfs.conf; \\\n" "    } > /target/etc/modprobe.d/zfs.conf; \\\n    echo 'options zfs zfs_arc_max=0' >> /target/etc/modprobe.d/zfs.conf; \\\n"
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'" "(got '0')"
new_case z08-zfs-arc-zero-later-file "$STATIC"
sub "    } > /target/etc/modprobe.d/zfs.conf; \\\n" "    } > /target/etc/modprobe.d/zfs.conf; \\\n    echo 'options zfs zfs_arc_max=0' > /target/etc/modprobe.d/zz-other.conf; \\\n"
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'" "(got '0')"
# ZFS gaps from Contesta's rerun: installs in late_command or with an architecture, the ARC floor,
# the kernel command line, and modprobe.d changed outside the echo writes (P16, P18, P19, P22, P23, P29)
new_case z09-zfs-late-apt-get-no-headers "$STATIC"
sub " linux-headers-amd64 zfs-dkms zfsutils-linux" ""
sub "    in-target update-initramfs -u; \\\n" "    in-target apt-get -y install zfsutils-linux; \\\n    in-target update-initramfs -u; \\\n"
expect 1 "zfs: pkgsel/include has zfsutils-linux but not linux-headers-amd64"
new_case z10-zfsutils-with-arch-no-headers "$STATIC"
sub " linux-headers-amd64 zfs-dkms zfsutils-linux" " zfsutils-linux:amd64"
expect 1 "zfs: pkgsel/include has zfsutils-linux but not linux-headers-amd64"
new_case z11-zfs-arc-below-floor "$STATIC"
sub "zfs_arc_max=536870912" "zfs_arc_max=1"
expect 1 "zfs: late_command doesn't echo 'options zfs zfs_arc_max=<bytes>'" "(got '1')"
new_case z12-zfs-arc-on-kernel-line "$STATIC"
sub "zfs-dkms zfs-dkms/note-incompatible-licenses note\n" "zfs-dkms zfs-dkms/note-incompatible-licenses note\nd-i debian-installer/add-kernel-opts string zfs.zfs_arc_max=0\n"
expect 1 "zfs: the kernel command line sets zfs.zfs_arc_max=0"
new_case z13-zfs-printf-later-file "$STATIC"
sub "    in-target update-initramfs -u; \\\n" "    printf '%s' 'options zfs zfs_arc_max=0' > /target/etc/modprobe.d/zz-other.conf; \\\n    in-target update-initramfs -u; \\\n"
expect 1 "zfs: preseed/late_command runs 'printf %s options zfs zfs_arc_max=0' on modprobe.d"
new_case z14-zfs-tee-later-file "$STATIC"
sub "    in-target update-initramfs -u; \\\n" "    echo 'options zfs zfs_arc_max=0' | tee /target/etc/modprobe.d/zz-other.conf; \\\n    in-target update-initramfs -u; \\\n"
expect 1 "zfs: preseed/late_command runs 'tee /target/etc/modprobe.d/zz-other.conf' on modprobe.d"
new_case z15-zfs-cap-removed "$STATIC"
sub "    in-target update-initramfs -u; \\\n" "    rm -f /target/etc/modprobe.d/zfs.conf; \\\n    in-target update-initramfs -u; \\\n"
expect 1 "zfs: preseed/late_command runs 'rm -f /target/etc/modprobe.d/zfs.conf' on modprobe.d"
new_case p12-no-zfs "$STATIC"
sub " linux-headers-amd64 zfs-dkms zfsutils-linux" ""
sub "        echo 'options zfs zfs_arc_max=536870912'; \\\n" ""
expect 0 "SUMMARY: all checks passed for 1 preseed(s)."
# The guard may reach /sys only through literal absolute /sys/ paths, which the test redirects to its fake /sys
new_case d22-guard-cd "$STATIC"
sub "    size=\$(cat /sys/block/sda/size" "    cd /sys || exit 1; size=\$(cat /sys/block/sda/size"
expect 1 "disk: the guard in partman/early_command changes directory with 'cd'"
new_case d23-guard-bare-sys "$STATIC"
sub "    size=\$(cat /sys/block/sda/size" "    d=/sys; test -d \"\$d\"; size=\$(cat /sys/block/sda/size"
expect 1 "disk: the guard in partman/early_command names sys other than in a literal absolute /sys/ path"
new_case d24-guard-dot-sys "$STATIC"
sub "    size=\$(cat /sys/block/sda/size" "    cat /./sys/block/sdb/size >/dev/null 2>&1; size=\$(cat /sys/block/sda/size"
expect 1 "disk: the guard in partman/early_command names sys other than in a literal absolute /sys/ path"
new_case d25-guard-relative-sys "$STATIC"
sub "    size=\$(cat /sys/block/sda/size" "    cat sys/block/sdb/size >/dev/null 2>&1; size=\$(cat /sys/block/sda/size"
expect 1 "disk: the guard in partman/early_command names sys other than in a literal absolute /sys/ path"
# Discovery: upper-case extension, symbolic link and subfolder
new_case f01-uppercase-extension "$STATIC" x.CFG
sub "; \\\n    in-target chage -d 0 root" ""
expect 1 "FAIL x.CFG: $POLICY_ROOT"
new_case f02-symbolic-link "$STATIC" real.txt
sub "; \\\n    in-target chage -d 0 root" ""
ln -s real.txt "$CASE_DIR/link.cfg"
expect 1 "FAIL link.cfg: $POLICY_ROOT"
new_case f03-subfolder "$STATIC"
mkdir -p "$CASE_DIR/sub"
mv "$CASE_FILE" "$CASE_DIR/sub/x.cfg"
sub "; \\\n    in-target chage -d 0 root" "" "$CASE_DIR/sub/x.cfg"
expect 1 "FAIL sub/x.cfg: $POLICY_ROOT"

# Print a blank line before the summary
echo
# Determine if any case failed
if [ "$FAILED" -gt 0 ]; then
    # A case failed; print the summary and exit 1
    echo "SELF-TEST: $FAILED of $((PASSED + FAILED)) case(s) failed."
    exit 1
fi
# All cases passed; print the summary and exit 0
echo "SELF-TEST: all $PASSED case(s) passed."
exit 0
}

# Run main, and exit on the same line, so nothing after it is ever read (ShellCheck: main always exits, so the exit is only a safeguard)
# shellcheck disable=SC2317
{ main "$@"; exit; }
