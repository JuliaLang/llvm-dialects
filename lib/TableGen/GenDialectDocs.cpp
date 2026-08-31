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

// Markdown documentation generator: renders the selected dialect's types and
// operations -- signatures, traits and the summary/description text from the
// TableGen definitions -- as a single Markdown document.

#include "llvm-dialects/TableGen/GenDialect.h"
#include "llvm-dialects/TableGen/Common.h"
#include "llvm-dialects/TableGen/DialectType.h"
#include "llvm-dialects/TableGen/Dialects.h"
#include "llvm-dialects/TableGen/NamedValue.h"
#include "llvm-dialects/TableGen/Operations.h"
#include "llvm-dialects/TableGen/Traits.h"

#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/TableGen/Record.h"

using namespace llvm_dialects;
using namespace llvm;

namespace {

/// Emit free-form summary/description text from a TableGen code block,
/// stripped of the block's leading/trailing blank lines and common
/// indentation. The text is emitted verbatim otherwise (it is typically
/// already Markdown-friendly prose with backticks).
void emitText(raw_ostream &out, StringRef text) {
  SmallVector<StringRef> lines;
  text.split(lines, '\n');

  while (!lines.empty() && lines.front().trim().empty())
    lines.erase(lines.begin());
  while (!lines.empty() && lines.back().trim().empty())
    lines.pop_back();
  if (lines.empty())
    return;

  size_t indent = StringRef::npos;
  for (StringRef line : lines) {
    if (line.trim().empty())
      continue;
    indent = std::min(indent, line.size() - line.ltrim().size());
  }
  if (indent == StringRef::npos)
    indent = 0;

  for (StringRef line : lines)
    out << (line.size() >= indent ? line.drop_front(indent) : line.ltrim())
        << '\n';
}

/// Whether a trait applies to the operation's declaration as a whole (as
/// opposed to per-value traits, which appear in the operation's traits list
/// once per value_traits entry and are rendered separately).
bool isFnTrait(const Trait *trait) {
  RecordTy *rec = trait->getRecord();
  for (const RecordTy *prop : rec->getValueAsListOfDefs("Properties")) {
    if (prop->getName() == "FnTrait")
      return true;
  }
  return false;
}

/// Render a trait for display. Named trait defs (NoUnwind, WillReturn, ...)
/// print as their name; anonymous instantiations of the known parameterized
/// trait classes are reconstructed from their fields, and anything else
/// falls back to the name of its most-derived superclass.
std::string renderTrait(const Trait *trait) {
  RecordTy *rec = trait->getRecord();
  if (!rec->isAnonymous())
    return rec->getName().str();

  if (rec->isSubClassOf("Memory"))
    return ("Memory<" + rec->getValueAsListInit("effects")->getAsString() +
            ">");

  if (rec->isSubClassOf("AllocSize")) {
    int64_t sizeArgIdx = rec->getValueAsInt("sizeArgIdx");
    int64_t numElemsArgIdx = rec->getValueAsInt("numElemsArgIdx");
    std::string result = "AllocSize<" + std::to_string(sizeArgIdx);
    if (numElemsArgIdx >= 0)
      result += ", " + std::to_string(numElemsArgIdx);
    return result + ">";
  }

  if (rec->isSubClassOf("AllocKind")) {
    std::string result;
    raw_string_ostream os(result);
    os << "AllocKind<[";
    ListSeparator sep;
    for (StringRef kind : rec->getValueAsListOfStrings("kinds"))
      os << sep << '"' << kind << '"';
    os << "]>";
    return result;
  }

  auto superclasses = rec->getSuperClasses();
  if (!superclasses.empty())
    return superclasses.back()->getName().str();
  return rec->getName().str();
}

/// Render a (ins ...) / (outs ...) list as inline code spans.
void emitValueList(raw_ostream &out, StringRef label,
                   ArrayRef<NamedValue> values) {
  out << "- **" << label << ":** ";
  if (values.empty()) {
    out << "none\n";
    return;
  }
  ListSeparator sep;
  for (const NamedValue &value : values)
    out << sep << '`' << value.toString() << '`';
  out << '\n';
}

} // anonymous namespace

void llvm_dialects::genDialectDocs(raw_ostream &out, RecordKeeperTy &records) {
  auto [context, dialect] = getSelectedDialect(records);

  out << "# `" << dialect->name << "` Dialect\n\n";
  if (!dialect->cppNamespace.empty())
    out << "C++ namespace: `" << dialect->cppNamespace << "`\n\n";

  if (!dialect->types.empty()) {
    out << "## Types\n\n";
    for (const DialectType *type : dialect->types) {
      out << "### `" << type->getMnemonic() << "`\n\n";
      if (!type->getSummary().empty())
        out << "> " << type->getSummary() << "\n\n";
      if (!type->typeArguments().empty())
        emitValueList(out, "Type arguments", type->typeArguments());
      if (!type->getDescription().empty()) {
        out << '\n';
        emitText(out, type->getDescription());
      }
      out << '\n';
    }
  }

  // The operation records themselves, for the pieces (like value_traits)
  // that the parsed representation does not retain.
  StringMap<RecordTy *> opRecords;
  for (RecordTy *rec : records.getAllDerivedDefinitions("Op"))
    opRecords[rec->getName()] = rec;

  out << "## Operations\n\n";
  for (const auto &opPtr : dialect->operations) {
    const Operation &op = *opPtr;

    out << "### `" << (op.useLlvmIntrinsicPrefix() ? "llvm." : "")
        << dialect->name << '.' << op.mnemonic << "`\n\n";

    if (!op.summary.empty())
      out << "> " << StringRef(op.summary).trim() << "\n\n";

    emitValueList(out, "Results", op.results);
    auto arguments = op.getFullArguments();
    emitValueList(out, "Arguments", arguments);
    SmallVector<const Trait *> fnTraits;
    for (const Trait *trait : op.traits) {
      if (isFnTrait(trait))
        fnTraits.push_back(trait);
    }
    if (!fnTraits.empty()) {
      out << "- **Traits:** ";
      ListSeparator sep;
      for (const Trait *trait : fnTraits)
        out << sep << '`' << renderTrait(trait) << '`';
      out << '\n';
    }

    auto recIt = opRecords.find(op.name);
    if (recIt != opRecords.end()) {
      RecordTy *rec = recIt->second;
      if (const ListInit *valueTraits =
              dyn_cast_or_null<ListInit>(rec->getValueInit("value_traits"))) {
        if (!valueTraits->empty()) {
          out << "- **Value traits:** ";
          ListSeparator sep;
          for (const Init *valueTrait : valueTraits->getElements()) {
            // A value_traits entry prints as e.g. "(NonNull ?:$result)";
            // drop the unset-value placeholder for readability.
            std::string text = valueTrait->getAsString();
            for (size_t pos; (pos = text.find("?:$")) != std::string::npos;)
              text.erase(pos, 2);
            out << sep << '`' << text << '`';
          }
          out << '\n';
        }
      }
    }

    if (!op.description.empty()) {
      out << '\n';
      emitText(out, StringRef(op.description));
    }
    out << '\n';
  }
}
