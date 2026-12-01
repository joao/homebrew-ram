# ram

Show the top apps by RAM usage on macOS. Each line has a coloured bar sized to the terminal, the amount of memory, its share of installed RAM, and the process count. A final line shows total memory in use, calculated the same way as Activity Monitor: app memory (anonymous minus purgeable), wired, and compressed.

## Install

```bash
brew tap joao/ram
brew install ram
```

## Usage

```bash
ram       # top 10 apps
ram 20    # top 20 apps
```
