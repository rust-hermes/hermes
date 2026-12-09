//===--- Unix/Watchdog.inc - Unix Watchdog Implementation -------*- C++ -*-===//
//
//                     The LLVM Compiler Infrastructure
//
// This file is distributed under the University of Illinois Open Source
// License. See LICENSE.TXT for details.
//
//===----------------------------------------------------------------------===//
//
// This file provides the generic Unix implementation of the Watchdog class.
//
//===----------------------------------------------------------------------===//

#include "llvh/Config/config.h"

#if defined(HAVE_UNISTD_H) && !defined(__wasi__)
#include <unistd.h>
#endif

namespace llvh {
  namespace sys {
    Watchdog::Watchdog(unsigned int seconds) {
#if defined(HAVE_UNISTD_H) && !defined(__wasi__)
      alarm(seconds);
#endif
    }

    Watchdog::~Watchdog() {
#if defined(HAVE_UNISTD_H) && !defined(__wasi__)
      alarm(0);
#endif
    }
  }
}
