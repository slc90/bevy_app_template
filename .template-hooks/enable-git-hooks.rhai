if !variable::get("is_init") {
    // On Windows, cargo-generate joins system command arguments into a cmd.exe command line.
    // Pass the destination as file data so shell metacharacters in paths stay literal.
    file::write(".template-hooks/destination.txt", env::destination_directory);
    system::command("pwsh", ["-NoProfile", "-NonInteractive", "-File", ".template-hooks/enable-git-hooks.ps1"]);
    print("Enabled pre-commit checks in the new Git repository.");
}

file::delete(".template-hooks");
