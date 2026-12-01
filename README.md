# ram

Show which apps are using the most RAM on your Mac.

By default you get the top 10. Each line has a coloured bar that shrinks to fit the terminal, the amount of memory, its share of installed RAM, and the process count.

A final line shows total memory in use. It is calculated the same way as Activity Monitor: app memory (anonymous minus purgeable), wired, and compressed.

![ram showing the top 10 apps](screenshot.png)

## Install

```bash
brew install joao/ram/ram
```

## Usage

```bash
ram       # top 10 apps
ram 20    # top 20 apps
```
