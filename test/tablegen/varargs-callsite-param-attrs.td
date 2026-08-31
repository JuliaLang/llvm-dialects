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

// A fully-varargs declaration cannot carry parameter attributes, so value
// traits on the fixed leading arguments of a variadic operation are applied
// per call site by the generated builder. Function and return attributes
// stay on the declaration.

// RUN: llvm-dialects-tblgen -gen-dialect-defs -dialect=test -I%S/../../include %s | FileCheck --check-prefixes=CHECK %s

// CHECK: attrBuilder.addAttribute(::llvm::Attribute::NoUnwind);
// CHECK-NOT: addParamAttribute
// CHECK-LABEL: BarrierOp::create
// CHECK: BarrierOp *op = ::llvm::cast<BarrierOp>(b.CreateCall(fn, args, instName));
// CHECK: op->addParamAttr(0, ::llvm::Attribute::ReadOnly);
// CHECK-NEXT: op->addParamAttr(0, ::llvm::Attribute::NoUndef);
// CHECK-NEXT: return op;

include "llvm-dialects/Dialect/Dialect.td"

def TestDialect : Dialect {
  let name = "test";
  let cppNamespace = "test";
}

def BarrierOp : Op<TestDialect, "barrier", [NoUnwind]> {
  let results = (outs);
  let arguments = (ins Ptr:$parent, varargs:$children);

  let value_traits = [
    (ReadOnly $parent), (NoUndef $parent),
  ];

  let summary = "variadic op with parameter attributes on the fixed argument";
}
