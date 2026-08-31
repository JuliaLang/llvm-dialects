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

// Operations with useLlvmIntrinsicPrefix are declared under the reserved
// "llvm." prefix, making them unknown intrinsics to LLVM. Unknown intrinsics
// are opaque but have capabilities plain functions lack; in particular, only
// intrinsics may return token values.

// RUN: llvm-dialects-tblgen -gen-dialect-defs -dialect=test -I%S/../../include %s | FileCheck --check-prefixes=CHECK %s

// CHECK-LABEL: bool TestDialect::isDialectOp(::llvm::StringRef funcName) {
// CHECK: funcName.consume_front("llvm.");
// CHECK-NEXT: return funcName.starts_with("test.");
// CHECK: const ::llvm::StringLiteral PreserveBeginOp::s_name{"llvm.test.preserve.begin"};
// CHECK-LABEL: PreserveBeginOp::create
// CHECK: ::llvm::FunctionType::get(::llvm::Type::getTokenTy(context), true);
// CHECK: const ::llvm::StringLiteral PreserveEndOp::s_name{"llvm.test.preserve.end"};
// CHECK-LABEL: PreserveEndOp::create
// CHECK: token->getType(),
// CHECK: OpDescription::get<test::PreserveBeginOp>() {
// CHECK-NEXT: static const ::llvm_dialects::OpDescription desc{false, "llvm.test.preserve.begin"};

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def PreserveBeginOp : Op<TestDialect, "preserve.begin", [NoUnwind]> {
  let results = (outs TokenTy:$token);
  let arguments = (ins varargs:$objects);

  let useLlvmIntrinsicPrefix = 1;

  let summary = "begin a preserve region over the given objects";
}

def PreserveEndOp : Op<TestDialect, "preserve.end", [NoUnwind]> {
  let results = (outs);
  let arguments = (ins TokenTy:$token);

  let useLlvmIntrinsicPrefix = 1;

  let summary = "end the preserve region identified by token";
}
