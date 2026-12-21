#!/bin/bash
#
# Integration Test Runner Script
# ------------------------------
# Runs Flutter integration tests (integration_test/test_session.dart) on a target platform
# (macOS, Linux, Windows, iOS, or Android) with optional test group filtering and log output collection.
#
# Parameters and Flags:
#   --setup              Include 'setup' test group
#                        (clears app configuration or uninstalls iOS/Android app before testing).
#   --onkyo              Include 'onkyo' test group.
#   --denon              Include 'denon' test group.
#   --android            Target platform Android.
#   --ios                Target platform iOS.
#   --macos              Target platform macOS.
#   --linux              Target platform Linux.
#   --windows            Target platform Windows.
#   -d, --device <id>    Specify custom target device ID (defaults to platform default, e.g. 'ios' or 'android').
#
# iOS Device Information:
#   List devices & IDs:  xcrun xctrace list devices
#   Favorite Device IDs:
#     - iPhone 18 Pro Simulator (27.2):     ECCFBAEB-FAB8-4F4E-8FD6-646BC1C7DD09
#     - iPhone Duo Simulator (27.2):        1865B816-F6DE-42F8-B510-9D95BD573D21
#
# Android Device Information:
#   List devices & IDs:  adb devices
#

# Exit immediately if any command exits with a non-zero status
set -e

# Get the directory where this script is located to find the prepare script
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )"

run_session() {
    local PLATFORM="$1"
    local CFG_FILE="$2"
    local FLUTTER_ARGS="$3"
    echo "Starting test on $PLATFORM in directory $(pwd)"
    # Only remove configuration if 'setup' is requested or no args are present (defaulting to all)
    if [[ -z "$FLUTTER_ARGS" ]] || [[ "$FLUTTER_ARGS" == *"setup"* ]]; then
        if [ -n "$CFG_FILE" ] && [ -f "$CFG_FILE" ]; then
            rm "$CFG_FILE"
            echo "Deleted configuration file: $CFG_FILE"
        fi
    fi
    TEST_FILES=("test_session.dart")
    for TEST_FILE in "${TEST_FILES[@]}"; do
        if flutter test -d "$PLATFORM" "integration_test/$TEST_FILE" "$FLUTTER_ARGS"; then
            echo "✅ $TEST_FILE finished successfully"
        else
            echo "❌ $TEST_FILE failed"
            exit 1
        fi
    done
}

test_mac() {
    local FLUTTER_ARGS="$1"
    CFG_FILE_MACOS="$HOME/Library/Containers/com.mkulesh.onpc/Data/Library/Preferences/com.mkulesh.onpc.plist"
    CFG_FILE_SAVED="./release/config/Library/Containers/com.mkulesh.onpc/Data/Library/Preferences"
    rm -f "$HOME"/Library/Containers/com.mkulesh.onpc/Data/*.log
    run_session "macos" "$CFG_FILE_MACOS" "$FLUTTER_ARGS"
    echo "Moving application logs"
    mv "$HOME"/Library/Containers/com.mkulesh.onpc/Data/release-test.log release/release-test-macos.log
    echo "Copying configuration file"
    mkdir -p "$CFG_FILE_SAVED"
    cp "$CFG_FILE_MACOS" "$CFG_FILE_SAVED"
}

test_linux() {
    local FLUTTER_ARGS="$1"
    CFG_FILE_LINUX="$HOME/.local/share/com.mkulesh.onpc/shared_preferences.json"
    CFG_FILE_SAVED="./release/config/.local/share/com.mkulesh.onpc"
    rm -f release-test.log
    run_session "linux" "$CFG_FILE_LINUX" "$FLUTTER_ARGS"
    echo "Moving application logs"
    mv release-test.log release/release-test-linux.log
    echo "Copying configuration file"
    mkdir -p "$CFG_FILE_SAVED"
    cp "$CFG_FILE_LINUX" "$CFG_FILE_SAVED"
}

test_windows() {
    local FLUTTER_ARGS="$1"
    local APPDATA_DIR="${APPDATA:-$HOME/AppData/Roaming}"
    APPDATA_DIR="${APPDATA_DIR//\\//}"
    CFG_FILE_WINDOWS="${APPDATA_DIR}/Mikhail Kulesh/Music Control/shared_preferences.json"
    CFG_FILE_SAVED="./release/config/Users/family/AppData/Roaming/Mikhail Kulesh/Music Control"
    rm -f release-test.log
    run_session "windows" "$CFG_FILE_WINDOWS" "$FLUTTER_ARGS"
    echo "Moving application logs"
    mv release-test.log release/release-test-windows.log
    echo "Copying configuration file"
    mkdir -p "$CFG_FILE_SAVED"
    cp "$CFG_FILE_WINDOWS" "$CFG_FILE_SAVED"
}

test_ios() {
    local FLUTTER_ARGS="$1"
    local DEVICE="${CUSTOM_DEVICE:-ios}"
    if [[ -z "$FLUTTER_ARGS" ]] || [[ "$FLUTTER_ARGS" == *"setup"* ]]; then
        echo "Clearing iOS app configuration on simulator..."
        xcrun simctl uninstall booted com.mkulesh.onpc 2>/dev/null || true
    fi
    echo "Starting test on iOS in directory $(pwd)"
    if flutter test -d "$DEVICE" --no-uninstall "integration_test/test_session.dart" "$FLUTTER_ARGS" > release-test-ios.tmp 2>&1; then
        echo "✅ test_session.dart completed"
    else
        echo "❌ test_session.dart aborted"
    fi
    grep "OnpcTestLog\|integration_test" release-test-ios.tmp | sed 's/.*onpc: *#[0-9]* *OnpcTestLog: //' > release/release-test-ios.log
}

test_android() {
    local FLUTTER_ARGS="$1"
    local DEVICE="${CUSTOM_DEVICE:-android}"
    if [[ -z "$FLUTTER_ARGS" ]] || [[ "$FLUTTER_ARGS" == *"setup"* ]]; then
        echo "Clearing Android app configuration..."
        adb uninstall com.mkulesh.onpc.plus 2>/dev/null || true
    fi
    echo "Starting test on Android in directory $(pwd)"
    if flutter test -d "$DEVICE" --no-uninstall "integration_test/test_session.dart" "$FLUTTER_ARGS" > release-test-android.tmp 2>&1; then
        echo "✅ test_session.dart completed"
    else
        echo "❌ test_session.dart aborted"
    fi
    grep "OnpcTestLog\|integration_test" release-test-android.tmp | sed 's/.*onpc: *#[0-9]* *OnpcTestLog: //' > release/release-test-android.log
}

# Get current host platform mode
get-host-platform() {
    if [[ "$(uname)" == "Darwin" ]]; then
        echo "macos"
    elif [[ "$(uname)" == "Linux" ]]; then
        echo "linux"
    elif [[ "$(uname)" == MINGW64* ]]; then
        echo "windows"
    else
        echo "❌ Error: Unsupported operating system $(uname)" >&2
        exit 1
    fi
}

main() {
    clear
    cd "${SCRIPT_DIR}"
    cd ..

    local SELECTED_GROUPS=""
    local TARGET_PLATFORM=""
    CUSTOM_DEVICE=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --setup)
                SELECTED_GROUPS="${SELECTED_GROUPS}setup,"
                shift
                ;;
            --onkyo)
                SELECTED_GROUPS="${SELECTED_GROUPS}onkyo,"
                shift
                ;;
            --denon)
                SELECTED_GROUPS="${SELECTED_GROUPS}denon,"
                shift
                ;;
            --android)
                TARGET_PLATFORM="android"
                shift
                ;;
            --ios)
                TARGET_PLATFORM="ios"
                shift
                ;;
            --macos)
                TARGET_PLATFORM="macos"
                shift
                ;;
            --linux)
                TARGET_PLATFORM="linux"
                shift
                ;;
            --windows)
                TARGET_PLATFORM="windows"
                shift
                ;;
            -d|--device)
                if [[ -n "$2" && "$2" != -* ]]; then
                    CUSTOM_DEVICE="$2"
                    shift 2
                else
                    echo "Error: Option $1 requires a device ID argument."
                    exit 1
                fi
                ;;
            *)
                echo "Error: Invalid argument '$1'. Allowed values: --setup, --onkyo, --denon, --android, --ios, --macos, --linux, --windows, -d|--device <id>"
                exit 1
                ;;
        esac
    done

    # Remove trailing comma
    SELECTED_GROUPS=${SELECTED_GROUPS%,}

    local TEST_ARGS=""
    if [ -n "$SELECTED_GROUPS" ]; then
        TEST_ARGS="--dart-define=GROUP=$SELECTED_GROUPS"
        echo "Running with groups: $SELECTED_GROUPS"
    fi

    # Default to host platform if no target platform specified
    if [[ -z "$TARGET_PLATFORM" ]]; then
        TARGET_PLATFORM=$(get-host-platform)
    fi

    case "$TARGET_PLATFORM" in
        android)
            test_android "$TEST_ARGS"
            ;;
        macos)
            test_mac "$TEST_ARGS"
            ;;
        linux)
            test_linux "$TEST_ARGS"
            ;;
        windows)
            test_windows "$TEST_ARGS"
            ;;
        ios)
            test_ios "$TEST_ARGS"
            ;;
        *)
            echo "Error: Unsupported target platform '$TARGET_PLATFORM'"
            exit 1
            ;;
    esac
}

main "$@"