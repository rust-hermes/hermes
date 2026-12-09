//===- Wasi/Signals.inc - WASI preview 1 signal support ---------*- C++ -*-===//
//
// WASI preview 1 has no signal delivery or process interrupts. Keep explicit
// callback execution from ErrorHandling working, but do not emulate OS signals.
//
//===----------------------------------------------------------------------===//

void llvh::sys::RunInterruptHandlers() {}

void llvh::sys::SetInterruptFunction(void (*IF)()) {}

bool llvh::sys::RemoveFileOnSignal(StringRef Filename, std::string *ErrMsg) {
  return false;
}

void llvh::sys::DontRemoveFileOnSignal(StringRef Filename) {}

void llvh::sys::AddSignalHandler(
    sys::SignalHandlerCallback FnPtr, void *Cookie) {
  insertSignalHandler(FnPtr, Cookie);
}

void llvh::sys::PrintStackTrace(raw_ostream &OS) {}

void llvh::sys::DisableSystemDialogsOnCrash() {}

void llvh::sys::PrintStackTraceOnErrorSignal(
    StringRef Argv0, bool DisableCrashReporting) {}

static bool findModulesAndOffsets(
    void **StackTrace,
    int Depth,
    const char **Modules,
    intptr_t *Offsets,
    const char *MainExecutableName,
    StringSaver &StrPool) {
  return false;
}
