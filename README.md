# README

This project implements a **simple string-based interpreter written in Lua**. The interpreter evaluates expressions written in a small functional-style language where operations are represented as function calls inside parentheses. The system parses expressions, evaluates built-in functions, and outputs results interactively.

## Overview

The interpreter processes input using two streams:

- **Active string** – the current expression being evaluated.
- **Passive string** – the output produced during evaluation.

Expressions are parsed character-by-character. When a function call is encountered, the interpreter extracts its parameters, executes the corresponding function, and inserts the result back into the active or passive stream depending on the evaluation mode.

A **stack of marks** is used internally to track function boundaries and parameter separators while parsing nested expressions.

## Features

### Built-in Functions

The language includes several built-in operations:

- **Input / Output**
  - `readstring`
  - `writestring`

- **String Management**
  - `definestring`
  - `removestring`
  - `callstring`
  - `resetstring`
  - `getcharacter`
  - `listnames`

- **File Operations**
  - `readfile`
  - `writefile`

- **Arithmetic**
  - `add`
  - `subtract`
  - `multiply`
  - `divide`

- **Logical Operations**
  - `and`
  - `or`
  - `not`

- **Comparisons**
  - `equal`
  - `less`
  - `greater`

- **Control Flow**
  - `if`

- **Pattern Utilities**
  - `beforepattern`
  - `afterpattern`

### String Definitions

Users can define named strings that behave like macros:
`(definestring,name,value)`


Defined strings can later be invoked using: `(callstring,name,arg1,arg2,...)`

Arguments can be referenced inside the string using `$1`, `$2`, etc.

### Expression Syntax

Expressions follow a simple functional format: `(function,param1,param2,...)`


Nested expressions are allowed, and results from inner expressions are evaluated before outer ones.

## Running the Interpreter

Run the Lua script:

```bash
lua main.lua
```

The interpreter will start an interactive prompt:

```bash
LSL->
```

Users can then enter expressions using the language syntax.
