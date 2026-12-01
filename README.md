# ram

List the apps using the most RAM on macOS.

Shows the top 10 by default. Pass a number to choose how many apps to list, for example `ram 20`. Each line has a coloured bar sized to the terminal, the memory used, its share of installed RAM, and the process count.

The summary line shows total memory in use, calculated the same way as Activity Monitor: app memory (anonymous minus purgeable), wired, and compressed.

![ram showing the top 10 apps](screenshot.png)

## Install

```bash
brew install joao/ram/ram
```

## Usage

```bash
ram          # top 10 apps
ram 20       # top 20 apps
ram --help   # show usage
```
