def main [] {
    if (home | path join ".claude/themes/reactive.json" | path exists) {
        json-preferences (home | path join ".claude/settings.json") { theme: "custom:reactive" }
    }
}
