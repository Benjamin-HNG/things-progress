# Things Progress

![Things Progress in the menu bar: a ring next to 5/8. Below, the ring at 1/8, 3/8, 6/8 and as a checkmark at 8/8](docs/hero.png)

A tiny Mac menu bar app that shows how far you are with today's to-dos in [Things 3](https://culturedcode.com/things/). Every time you complete one, the ring closes a little more.

> **This app is 100% vibe-coded.** I described what I wanted, and an AI (Claude) wrote all of the code and this README. I use it myself, but I haven't reviewed the code line by line. It is one short Swift file, so feel free to read it before you install it.

## What it does

- Shows completed and total to-dos for today, for example `3/8`, next to a progress ring.
- Turns the ring into a checkmark when everything is done.
- Appears when Things is open and disappears when you quit Things.
- Updates about every 15 seconds, and right away when you switch from Things to another app.
- Click it for the percentage, a shortcut to your Today list and a **Start at Login** option.

![The open menu: 5 of 8 done (62%), Open Today in Things, Refresh, Start at Login, Quit Things Progress](docs/menu.png)

*The pictures are illustrations with sample numbers.*

It only reads from Things and never changes your to-dos. It doesn't connect to the internet.

## What you need

- A Mac with macOS 13 or later
- Things 3 for Mac

## How to install it

You don't need an AI or any programming knowledge, just three commands. Your Mac builds the app itself, so there is no download that macOS would block.

1. Open the **Terminal** app (press <kbd>⌘</kbd> <kbd>Space</kbd>, type "Terminal", press <kbd>Return</kbd>).

2. Install Apple's free Command Line Tools. Paste this, press <kbd>Return</kbd> and follow the window that opens. If it says they are already installed, go to the next step.

   ```bash
   xcode-select --install
   ```

3. When that has finished, download this project:

   ```bash
   git clone https://github.com/Benjamin-HNG/things-progress.git ~/things-progress
   ```

4. Build and start the app:

   ```bash
   ~/things-progress/install.sh
   ```

5. Open Things. macOS asks whether Things Progress may control Things. Click **Allow**; the app needs this to count your to-dos.

6. Click the ring in the menu bar and choose **Start at Login**, so it is there after a restart too.

## What gets counted

- **Done:** every to-do you completed today, even if it wasn't in your Today list.
- **Total:** those, plus everything still open in Today.
- Canceled to-dos don't count.

## If something doesn't work

- **There is no ring:** check that Things is open. On a MacBook with a notch, macOS hides menu bar items when there are too many, so try quitting a few others.
- **The ring is gray:** click it to see why. If it says there is no access, go to **System Settings › Privacy & Security › Automation** and turn on Things for Things Progress.
- **It asks for permission again after an update:** that is normal, because macOS treats each newly built version as a new app.

## Update

```bash
git -C ~/things-progress pull && ~/things-progress/install.sh
```

## Uninstall

Click the ring, turn off **Start at Login** and choose **Quit Things Progress**. Then run:

```bash
rm -rf ~/Applications/"Things Progress.app" ~/things-progress
```

## Good to know

This is an unofficial project. It isn't made by, affiliated with or endorsed by Cultured Code, the makers of Things.

Licensed under the [MIT License](LICENSE).
