/*
 ***********************************************************************************************************************
 * Copyright (c) 2026 Advanced Micro Devices, Inc. All Rights Reserved.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 ***********************************************************************************************************************
 */

// typedArgOverloadDeclaration derives the declared function type from the
// builder arguments, which is not possible with a variadic argument list.

// RUN: not --crash llvm-dialects-tblgen -gen-dialect-defs -dialect=test -I%S/../../include %s 2>&1 | FileCheck --check-prefixes=CHECK %s

// CHECK: VarArgTypedOp: typedArgOverloadDeclaration cannot be used together with a variadic argument list

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def VarArgTypedOp : Op<TestDialect, "vararg.typed", []> {
  let results = (outs Ptr:$result);
  let arguments = (ins I64:$size, varargs:$args);

  let typedArgOverloadDeclaration = 1;

  let summary = "op with a variadic argument list and a typed declaration";
}
