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

#include "llvm-dialects/TableGen/Common.h"
#include "llvm/Support/raw_ostream.h"

#include <memory>
#include <utility>

namespace llvm {
class RecordKeeper;
} // namespace llvm

namespace llvm_dialects {

class GenDialect;
class GenDialectsContext;

/// Parse the records and return the dialect selected with the --dialect
/// option (reporting a fatal error if there is none), together with the
/// context that owns it.
std::pair<std::unique_ptr<GenDialectsContext>, GenDialect *>
getSelectedDialect(RecordKeeperTy &records);

void genDialectDecls(llvm::raw_ostream &out, RecordKeeperTy &records);
void genDialectDefs(llvm::raw_ostream &out, RecordKeeperTy &records);
void genDialectDocs(llvm::raw_ostream &out, RecordKeeperTy &records);

} // namespace llvm_dialects
