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

// Markdown documentation generation for a dialect: types, operations with
// signatures, traits, value traits, and summary/description text.

// RUN: llvm-dialects-tblgen -gen-dialect-docs -dialect=test -I%S/../../include %s | FileCheck --check-prefixes=CHECK %s

// CHECK-LABEL: # `test` Dialect
// CHECK: C++ namespace: `test`
// CHECK-LABEL: ## Types
// CHECK: ### `handle`
// CHECK: > an opaque handle
// CHECK: The full description of the handle type.
// CHECK-LABEL: ## Operations
// CHECK: ### `test.alloc`
// CHECK: > allocate uninitialized memory
// CHECK: - **Results:** `Ptr:$result`
// CHECK: - **Arguments:** `(IntegerType any):$size`
// CHECK: - **Traits:** `NoUnwind`, `Memory<[(read InaccessibleMem)]>`, `AllocSize<0>`, `AllocKind<["alloc", "uninitialized"]>`
// CHECK: - **Value traits:** `(NonNull $result)`
// CHECK: Allocates `size` bytes of uninitialized memory.
// CHECK: ### `llvm.test.preserve`
// CHECK: > preserve the given values
// CHECK: - **Results:** none
// CHECK: - **Arguments:** `any:$objects`

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def HandleType : DialectType<TestDialect, "handle"> {
  let typeArguments = (args);

  let defaultGetterHasExplicitContextArgument = true;

  let summary = "an opaque handle";
  let description = [{
    The full description of the handle type.
  }];
}

def AllocOp : Op<TestDialect, "alloc",
                 [NoUnwind, Memory<[(read InaccessibleMem)]>, AllocSize<0>,
                  AllocKind<["alloc", "uninitialized"]>]> {
  let results = (outs Ptr:$result);
  let arguments = (ins (IntegerType any):$size);

  let typedArgOverloadDeclaration = 1;

  let value_traits = [
    (NonNull $result),
  ];

  let summary = "allocate uninitialized memory";
  let description = [{
    Allocates `size` bytes of uninitialized memory.
  }];
}

def PreserveOp : Op<TestDialect, "preserve", []> {
  let results = (outs);
  let arguments = (ins varargs:$objects);

  let useLlvmIntrinsicPrefix = 1;

  let summary = "preserve the given values";
}
