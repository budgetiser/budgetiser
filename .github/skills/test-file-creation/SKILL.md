---
name: test-file-creation
description: Guidance for when to create new test files in this repository.
---

# Test file creation

Do not create a new test file unless the user explicitly asks for tests or asks you to create a test file. A request to implement or fix functionality, validate a change, or run tests does not by itself authorize creating a new test file.

When the user requests tests, prefer adding coverage to an appropriate existing test file. Create a new test file only when it is needed to fulfill that request. Running existing tests is allowed when relevant; do not create test files solely to perform validation.
