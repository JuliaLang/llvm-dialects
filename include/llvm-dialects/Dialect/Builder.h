/*
 ***********************************************************************************************************************
 * Copyright (c) 2022 Advanced Micro Devices, Inc. All Rights Reserved.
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

#pragma once

#include "llvm-dialects/Dialect/Dialect.h"
#include "llvm-dialects/Dialect/Utils.h"

#include "llvm/IR/IRBuilder.h"

namespace llvm_dialects {

class Builder : public llvm::IRBuilder<> {
  DialectContext& m_dialects;
  llvm::SmallVector<llvm::OperandBundleDef, 2> m_bundles;
public:
  explicit Builder(llvm::LLVMContext& context)
      : IRBuilder(context), m_dialects(DialectContext::get(context)) {}

  explicit Builder(llvm::BasicBlock* block)
      : IRBuilder(block), m_dialects(DialectContext::get(getContext())) {}

  explicit Builder(llvm::Instruction* instruction)
      : IRBuilder(instruction), m_dialects(DialectContext::get(getContext())) {}

  Builder(llvm::BasicBlock *block, llvm::BasicBlock::iterator it)
      : IRBuilder(block, it), m_dialects(DialectContext::get(getContext())) {}

  template <typename DialectT>
  DialectT& getDialect() const {return m_dialects.getDialect<DialectT>();}

  template <typename Op, typename... Args> Op *create(Args &&...args) {
    Op *op = Op::create(*this, std::forward<Args>(args)...);
    assert(runInstructionVerifier([op](llvm::raw_ostream &errs) {
      return op->verifier(errs);
    }, op));
    return op;
  }

  /// RAII scope that attaches the given operand bundles to every call
  /// created through this builder -- including dialect ops built with
  /// create<Op>() -- for the lifetime of the scope. Scopes may nest; each
  /// scope replaces the bundles of the enclosing one and restores them on
  /// exit.
  class WithOperandBundles {
    Builder &m_builder;
    llvm::SmallVector<llvm::OperandBundleDef, 2> m_saved;

  public:
    WithOperandBundles(Builder &builder,
                       llvm::ArrayRef<llvm::OperandBundleDef> bundles)
        : m_builder(builder), m_saved(std::move(builder.m_bundles)) {
      m_builder.m_bundles.assign(bundles.begin(), bundles.end());
    }
    ~WithOperandBundles() { m_builder.m_bundles = std::move(m_saved); }

    WithOperandBundles(const WithOperandBundles &) = delete;
    WithOperandBundles &operator=(const WithOperandBundles &) = delete;
  };

  llvm::ArrayRef<llvm::OperandBundleDef> getOperandBundles() const {
    return m_bundles;
  }

  // Shadow the bundle-less CreateCall overloads so that calls created
  // through this builder pick up the operand bundles of the active
  // WithOperandBundles scope (none by default). The remaining overloads --
  // including the explicit-bundles ones -- stay visible via the
  // using-declaration.
  using llvm::IRBuilder<>::CreateCall;

  llvm::CallInst *CreateCall(llvm::FunctionType *FTy, llvm::Value *Callee,
                             llvm::ArrayRef<llvm::Value *> Args = {},
                             const llvm::Twine &Name = "",
                             llvm::MDNode *FPMathTag = nullptr) {
    return llvm::IRBuilder<>::CreateCall(FTy, Callee, Args, m_bundles, Name,
                                         FPMathTag);
  }

  llvm::CallInst *CreateCall(llvm::FunctionCallee Callee,
                             llvm::ArrayRef<llvm::Value *> Args = {},
                             const llvm::Twine &Name = "",
                             llvm::MDNode *FPMathTag = nullptr) {
    return llvm::IRBuilder<>::CreateCall(Callee, Args, m_bundles, Name,
                                         FPMathTag);
  }
};

} // namespace llvm_dialects
