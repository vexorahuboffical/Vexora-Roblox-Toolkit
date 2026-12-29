# Publishing on GitHub

1. Create a GitHub account, then a **new public repository** named `vexora-roblox-toolkit`.
   Do not add a README, license or .gitignore there; this project has them.
2. Unzip the project and open a terminal inside the `vexora-roblox-toolkit` folder.
3. Run:

```bash
git init
git add .
git commit -m "Initial release v0.1.0"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/vexora-roblox-toolkit.git
git push -u origin main
```

4. Replace `YOUR_USERNAME` in `README.md`, then commit and push.
5. Check the **Actions** tab for the CI result.
6. After the Studio checklist passes, create a release tagged `v0.1.0`.

GitHub Desktop also works: add the folder as a local repository and publish it.

Avoid drag-and-drop upload in the browser: it can easily miss the hidden `.github`
folder and `.gitignore`.

## Growing the community
Enable Discussions, label beginner tasks `good first issue`, and record changes in `CHANGELOG.md`.
