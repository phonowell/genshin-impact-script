#Requires AutoHotkey v2.0

class TestRunner {
    __New() {
        this.tests := []
        this.failures := []
        this.passes := 0
    }

    Add(name, callback) {
        this.tests.Push({
            name: name,
            callback: callback,
        })
    }

    Run() {
        for test in this.tests {
            try {
                test.callback.Call()
                this.passes += 1
                this.Write("[PASS] " test.name "`n")
            } catch as err {
                this.failures.Push({
                    name: test.name,
                    message: err.Message,
                })
                this.Write("[FAIL] " test.name ": " err.Message "`n")
            }
        }

        this.PrintSummary()
        return this.failures.Length ? 1 : 0
    }

    PrintSummary() {
        this.Write("`nTest summary`n")
        this.Write("Passed: " this.passes "`n")
        this.Write("Failed: " this.failures.Length "`n")

        for failure in this.failures {
            this.Write(
                Format(" - {1}: {2}`n", failure.name, failure.message)
            )
        }
    }

    Write(message) {
        OutputDebug(message)
        FileAppend(message, "*")
    }
}
