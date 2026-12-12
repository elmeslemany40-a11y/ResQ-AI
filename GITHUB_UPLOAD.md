# GitHub handoff

1. Extract the archive; open the inner `ResQ_AI` folder in VS Code. Test `START_WINDOWS.bat` and reopen the PKT. Do not upload the ZIP as the repository.
2. Create a new **private** GitHub repository called `ResQ-AI`. Leave README, license and gitignore unchecked. If a repository already exists, use its existing clone and commit changes rather than overwriting history.
3. In the terminal, run:

```powershell
git --version
git init -b main
git add .
git status --short
git diff --cached --stat
```

4. Inspect staged files. `.gitignore` excludes `.venv`, raw input folders and `*.pkt`. The native PKT contains lab passwords; it remains in the local submission archive and should be transferred privately to the instructor. If the competition requires a public repository, obtain team consent, remove personal identifiers and course-owned material where necessary, rotate any exposed credentials, and review original notebooks/reports for sensitive content. No public-release guarantee is made.
5. Commit and push (replace YOUR_USERNAME):

```powershell
git commit -m "Release ResQ AI competition submission"
git remote add origin https://github.com/YOUR_USERNAME/ResQ-AI.git
git push -u origin main
```

Sign in using Git Credential Manager or GitHub browser authentication. If Git asks for identity, set `git config user.name "Your Name"` and `git config user.email "your verified email"`. Never use a password or token in the remote URL.
6. Check GitHub repository file listing and README links. Give judges access to the private repository or provide the full submission archive through the competition's designated channel. If a public sanitized repo excludes PKT, the local dashboard download link for that file will be unavailable on a fresh clone; obtain the PKT privately. GitHub Pages is static hosting and does not execute FastAPI.

Official reference: https://docs.github.com/en/migrations/importing-source-code/using-the-command-line-to-import-source-code/adding-locally-hosted-code-to-github
