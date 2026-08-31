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

// Operations can declare VFABI vector variants: the builder declares the
// widened `<name>.vN` functions and annotates every created call with the
// "vector-function-abi-variant" attribute so that LLVM's vectorizers can
// widen calls to the operation. 'u' parameters stay scalar (loop-uniform).

// RUN: llvm-dialects-tblgen -gen-dialect-defs -dialect=test -I%S/../../include %s | FileCheck --check-prefixes=CHECK %s

// CHECK-LABEL: GcLoadedOp::getVectorLength
// CHECK: matchVectorVariantDecl(
// CHECK-LABEL: GcLoadedOp::create
// CHECK: module.getOrInsertFunction("test.gc_loaded.v2", ::llvm_dialects::getVectorVariantType(fnType, 2, "uv"),
// CHECK: module.getOrInsertFunction("test.gc_loaded.v4", ::llvm_dialects::getVectorVariantType(fnType, 4, "uv"),
// CHECK: op->addFnAttr(::llvm::Attribute::get(context, "vector-function-abi-variant", "_ZGV_LLVM_N2uv_test.gc_loaded(test.gc_loaded.v2),_ZGV_LLVM_N4uv_test.gc_loaded(test.gc_loaded.v4)"));
// CHECK-NEXT: return op;
// CHECK-LABEL: SquareOp::create
// CHECK: module.getOrInsertFunction("test.square.v4", ::llvm_dialects::getVectorVariantType(fnType, 4, "v"),
// CHECK: "_ZGV_LLVM_N4v_test.square(test.square.v4)"

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def GcLoadedOp : Op<TestDialect, "gc_loaded",
                    [Memory<[]>, NoSync, NoUnwind, WillReturn, NoRecurse]> {
  let results = (outs Ptr:$result);
  let arguments = (ins Ptr:$base, Ptr:$tracked);

  let vectorVariants = [2, 4];
  let vectorParameters = "uv";

  let summary = "an op whose base argument stays uniform across lanes";
}

def SquareOp : Op<TestDialect, "square", [Memory<[]>, NoUnwind, WillReturn]> {
  let results = (outs I64:$result);
  let arguments = (ins I64:$value);

  let vectorVariants = [4];

  let summary = "an op with the default all-vector parameter kinds";
}
