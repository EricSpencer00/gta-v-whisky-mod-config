# Whisky Script Hook fiber fix

This companion lets the supported Script Hook V build retrieve the correct
Windows fiber pointer under macOS Wine. It changes process memory only; it does
not modify or redistribute ScriptHookV.dll.

## Supported build

Script Hook V 3889.0/1158.13, distributed July 15, 2026:

```text
126be57ca9dca00e471f9de611766009c900aad88f89ae6c2926ec62e5aaeb4f
```

That is the SHA-256 of the pristine ScriptHookV.dll. Different or previously
patched files are refused. Obtain Script Hook from its original publisher:
http://www.dev-c.com/gtav/scripthookv/

## Install

1. Close GTA V completely.
2. Restore the pristine supported ScriptHookV.dll if a diagnostic patch was used.
3. Put `000_WhiskyFiberFix.asi` beside GTA5.exe, ScriptHookV.dll, and the existing
   ASI loader. Keep the desired Story Mode trainer installed.
4. Launch Story Mode. `WhiskyFiberFix.log` should report `ACTIVE`.

Remove `000_WhiskyFiberFix.asi` to uninstall. There is no on-disk Script Hook
patch to undo. A future Script Hook update requires a reviewed compatibility
update; this companion deliberately skips unknown binaries.

## Build

Run `sh build.sh` with x86_64-w64-mingw32-gcc available. The build uses a small
SHA-256 implementation so DLL process attach does not need to initialize a
cryptographic provider or wait for another thread.

## What changes

On Windows, `gs:[0x20]` contains the fiber pointer. This macOS Wine runtime uses
a different GS base and mirrors selected Windows fields, including `gs:[0x30]`
for the real TEB pointer. It does not mirror `gs:[0x20]`.

Script Hook's direct read at RVA 0x22b7 consequently saved 0x8ff as its return
fiber. The captured exception showed SwitchToFiber dereferencing that invalid
value. GTA's primary thread exited, leaving its loading animation running.

The companion replaces that nine-byte read with a relative call to a small
thunk in unused padding in the existing executable page at RVA 0x4b560. The
thunk reads `gs:[0x30]`, then `[TEB+0x20]`. It preserves flags and registers
other than RAX, matching the original instruction's effects.

Before applying the fix it verifies the complete file hash, loaded module path,
PE identity, original instruction bytes, and unused padding. It restores page
protections and flushes the instruction cache. It does not bypass GTA's loading
checks or invoke game natives from an invalid context.

## Validation

- NativeTrainer reached Story Mode, opened, and teleported the player with the
  initial diagnostic fix that retained ConvertThreadToFiber's returned pointer.
- The companion build passes compiler warnings as errors.
- SHA-256 agrees with Python hashlib on 14 input sizes covering block padding
  and streaming boundaries, and with the recorded pristine DLL hash.
- Live validation: the companion reported ACTIVE with the pristine on-disk DLL,
  and Giga's full menu opened inside Story Mode after adding native d3dx11_43.
