<h1 align="Center">PolyLife</h1>

> 🚧 Still under development.
<p>A 3d Low-poly survival game.</p>

<h2 align="left">Description</h2>

<p>This is a game I created to learn about LÖVR (Lua Framework). This project still under development, not fully done yet.</p>

<p>For further information about LÖVR, visit its official website: https://lovr.org</p>

<h2 align="left">Controls</h2>

- `e`         => Enable/disable terrain editing mode
- `b`         => Spawn boxes
- `lshift`    => Sprint
- `lctrl`     => Walk
- `esc`       => Show cursor
- `backspace` => Hide cursor

<h2 align="left">Game Structure</h2>

```bash
Polylife
│
├── conf.lua
│
└── main.lua
       │
       └── world.lua
       │      │
       │      └── marching_tables.lua
       │      │
       │      └── chunk.lua
       │
       └── player.lua
       │
       └── messages.lua
```

<h2 align="left">How to run (If interested)</h2>

> ⚠️ Warning: The game may contain many bugs or some unexpected issues as it is still under development.

- <h3>Clone this repository</h3>

```bash
git clone https://github.com/003-aldienhw/PolyLife.git
```

- <h3>Go to the root folder</h3>

```bash
cd PolyLife
```

- <h3>Run the game</h3>

```bash
lovr PolyLife
```

> Note: Try to modify the `conf.lua` in PolyLife project folder if you have issues with the window.
