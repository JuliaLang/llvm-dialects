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

// An operation with type-overloaded arguments normally gets a fully-varargs
// declaration. With typedArgOverloadDeclaration, the declared function type
// is derived from the actual argument types instead, which allows the
// declaration to carry parameter-referencing attributes such as allocsize.

// RUN: llvm-dialects-tblgen -gen-dialect-defs -dialect=test -I%S/../../include %s | FileCheck --check-prefixes=CHECK %s

// CHECK-LABEL: TypedAllocOp::create
// CHECK-NOT: FunctionType::get(::llvm::PointerType::get(context, 0), true)
// CHECK: auto fnType = ::llvm::FunctionType::get(::llvm::PointerType::get(context, 0), {
// CHECK-NEXT: size->getType(),
// CHECK-NEXT: }, false);
// CHECK-LABEL: UntypedAllocOp::create
// CHECK: auto fnType = ::llvm::FunctionType::get(::llvm::PointerType::get(context, 0), true);

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def TypedAllocOp : Op<TestDialect, "typed.alloc", [AllocSize<0>]> {
  let results = (outs Ptr:$result);
  let arguments = (ins (IntegerType any):$size);

  let typedArgOverloadDeclaration = 1;

  let summary = "allocation op with a typed declaration";
}

def UntypedAllocOp : Op<TestDialect, "untyped.alloc", []> {
  let results = (outs Ptr:$result);
  let arguments = (ins (IntegerType any):$size);

  let summary = "allocation op with the default fully-varargs declaration";
}
