# Install the AI mission-editing assistant

> **Audience**: VEAF mission makers who want to create and edit a mission in natural language with an AI assistant (Claude, Gemini or another AI), connected to the `veaf-mission-mcp` server.

The VEAF tools hold everything the assistant needs: the MCP server that acts on your missions (the "hands"), the authoring guide that tells it how to go about it (the "brain"), the known limitations of the tools and of DCS, and the instructions to build a complete mission.
Nothing to fetch elsewhere, neither on GitHub nor in the documentation: once the tools are installed and the assistant connected, just ask it to "create a mission".
What you can ask it is listed in [AI_ASSISTANT_CATALOG.md](AI_ASSISTANT_CATALOG.en.md).

> **In five steps**
>
> 1. Choose an AI in the table [Which AI to choose?](#which-ai), OpenCode for instance.
> 2. Install it on your PC, open an account with it if it asks for one, and [choose a model in it](#which-model): the model does the work.
> 3. Start it and tell it: "install the VEAF AI tools: https://veaf.github.io/documentation/latest/en/mission-maker/AI_ASSISTANT_INSTALL/".
>    With Claude Desktop in chat mode, which runs no command, type [the five commands](#for-an-ai-assistant) in PowerShell yourself instead.
> 4. When it tells you to, quit it completely and start it again: it reads its tools only at start-up.
> 5. Tell it: "create a DCS mission".

## The demo video {#demo-video}

The five steps, done on an empty Windows PC with a free AI: the install, then a complete mission with its briefing.
Six minutes; building the mission, half an hour in reality, is sped up.

<iframe src="https://www.youtube-nocookie.com/embed/X3tJr130jSU?cc_load_policy=1&cc_lang_pref=en" title="Create a DCS World mission with a free AI" style="width:100%;aspect-ratio:4/3;border:0" allow="accelerometer; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share" referrerpolicy="strict-origin-when-cross-origin" allowfullscreen loading="lazy"></iframe>

## Which AI to choose? {#which-ai}

It takes an application that can start an MCP server **on your PC**: chats in the browser (ChatGPT web, Le Chat, the Gemini app) cannot.
Free offers change often; this table dates from October 2026, and no vendor publishes its exact free quota.

| Application | Free | What it does with VMCT |
|---|---|---|
| **Claude Desktop** (chat mode) | free plan, limited quota; Anthropic does not say whether that plan takes a local server (to be checked) | the simplest to start with: it builds the mission and its briefing with the VEAF actions, but runs no program on your PC — neither the install nor an Open Training's maps and README |
| **ChatGPT Desktop, Codex tab** | included in the free plan, limited quota | everything, install included; a developer-oriented interface |
| **OpenCode** | free models offered for a limited time | everything, install included, with a [well-chosen](#which-model) model; used in a terminal |
| **Antigravity** (Google) | free, weekly quotas | everything, install included; it is a code editor |
| **Claude Cowork** (in Claude Desktop) | paid Claude plan, Pro and up according to third-party guides of October 2026 (to be checked on Anthropic's pricing page) | everything but launching DCS; the assistant runs in the cloud and the VEAF tools on your PC: see [Claude Cowork](#cowork) |
| **Claude Code** | paid Claude subscription | everything; the tool VMCT is developed with |

**Gemini CLI** is still connected by `ai-setup`, but it no longer serves free Google accounts since June 2026: Google replaces it with Antigravity.

### Choosing the model {#which-model}

In OpenCode, Codex or Antigravity the application can run commands, but the **model** chosen in it decides whether it uses them well: understanding the instruction, picking the right tool, keeping track over twenty steps or so.
Two free models of the same OpenCode, with the same tools, gave one a successful install in three minutes and the other nothing after seven.
Nothing in a model's description says which will succeed; three rules are enough:

1. **The install is the test.** If after five minutes the AI has not run the VEAF tools' updater, it will not get there: stop it, change the model and start again.
   An AI that opens the page in a browser and scrolls through it instead of running the commands is off to a bad start.
2. **Prefer a model that does not keep your data.** OpenCode says so for each of its free models; during their free period, some are improved with what you send them.
3. **A model that managed the install usually manages the mission**: it is the same work, longer.

In our tests of October 2026, on OpenCode, **DeepSeek v4.1 Flash** (free, no data retention) installed the tools in two to three minutes and then built a complete mission; **Big Pickle**, the model offered by default, did not manage the install.
One test each, and the list of free models changes often: take it as a starting point, and rule 1 as the judge.

## For an AI assistant: installing everything {#for-an-ai-assistant}

This section is also read by the AI itself: tell it "install the VEAF tools following https://veaf.github.io/documentation/latest/en/mission-maker/AI_ASSISTANT_INSTALL/" and it does what follows.
That takes an AI that can run commands on your PC, such as Codex, OpenCode, Antigravity or Claude Code.
**Claude Desktop in chat mode cannot**: then type these commands yourself, in PowerShell (Start menu → "PowerShell"):

```powershell
New-Item -ItemType Directory -Force "$env:USERPROFILE\VEAF\tools" | Out-Null
Set-Location "$env:USERPROFILE\VEAF\tools"
Invoke-WebRequest https://github.com/VEAF/VEAF-Mission-Creation-Tools/releases/download/published-latest/veaf-tools-updater.exe -OutFile veaf-tools-updater.exe -UseBasicParsing
.\veaf-tools-updater.exe
.\veaf-tools.exe ai-setup
```

1. The `%USERPROFILE%\VEAF\tools` folder receives the tools: it is their permanent place, apart from your missions.
2. `veaf-tools-updater.exe` downloads the latest version and installs `veaf-tools.exe` next to it.
3. `veaf-tools.exe ai-setup` connects the server to every AI assistant installed on the PC — Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode, [Cherry Studio](#cherry-studio) — and says for each what it did.

Then **quit the AI assistant completely and start it again**: it reads its servers only at start-up.
If you type the commands yourself for Claude Desktop, quit it **before** `ai-setup`: it keeps its settings in the same file, and could write its own copy back over it.

> **Windows security**: if Windows blocks a downloaded `.exe`, right-click → **Properties** → tick **Unblock** → **OK**.

**How to tell it works**: ask the assistant "which version of veaf-tools are you using?".
It must answer with the installed version, the one `.\veaf-tools.exe about` shows.

## Using the assistant {#use}

Ask in natural language.
For a new mission, "create a mission" is enough: the assistant asks which of the three kinds you want, then loads the instructions that go with it.

- **An objective mission, played in one session**: a package, one or more objectives, a threat, a way home.
  The assistant asks for the map, the aircraft and the number of pilots, the length of the session and the kind of mission, then **proposes a scenario**.
  Ask for others as often as you like, ask your questions; nothing is written until you have approved a scenario.
  Then it builds the mission and its briefing.
- **An Open Training mission**: a VEAF training mission on a whole map — airfields, support, air defence, graded training zones, combat zones, QRA, CAP, weather.
  The assistant asks only four or five questions: the map, the era, the template, a mission to take after if any, the escorts.
- **A persistent campaign**: one mission that runs for weeks on a server, zones that change hands, a front that moves on its own.
  The assistant asks for the map, your side and the front, then builds the campaign and its mission; the [campaign page](PERSISTENT_CAMPAIGN.en.md#with-an-ai) says what to tell it, step by step.

It also asks where to create the mission folder, if it has none yet.
An objective mission's briefing — document and its PDF, maps, DCS briefing pictures — is produced by the tools themselves, even with Claude Desktop in chat mode; an Open Training's maps and README still take an AI that runs programs, and one that cannot tells you what it could not produce.
To change an existing mission, give it the path of its folder and describe what you want:

> "In my mission `Documents\VEAF\Missions\Syria`, add a long-range SAM combat zone north of Damascus."

The assistant places the elements, validates and builds the `.miz` without you leaving the conversation.

Two pieces of advice hold for every AI:

- **Say how the sortie should be flown.** If you have an idea of the profile ("terrain masking through the valleys", "pop-up from the sea"), say it when you choose the scenario: the assistant brings general knowledge, you bring the pilot's eye.
- **Check the result in DCS before sharing it.** The assistant does not launch DCS: the list it gives you at the end is the list to check in game.

### Claude Cowork {#cowork}

In Cowork the assistant runs in the cloud, and reaches your PC through the Claude Desktop app: the VEAF tools run on your PC, under your Windows account.
`ai-setup` declares them to Claude Desktop, and Cowork uses them as they are: in a Cowork session the VEAF actions show under the name `veaf-mission-editor`.
It works, once you know how the two halves talk to each other:

1. **Connect your missions folder before asking for a mission.** Claude Desktop's "Add folder" button, then an empty folder, for example `Documents\VEAF\Missions`: the assistant only sees the files of the folders you connect.
2. **Give it the full path where to create the mission.** Otherwise it guesses: in the session we learnt this from, it aimed at another Windows account's profile on the PC and got "Access denied".
3. **A folder must be both connected and writable by your account.** Connecting it lets the assistant read it; the VEAF tools write there with your own Windows rights.
4. **Cowork has no `/export` command**, but asking the assistant to export the session as JSON works: that is what to send us when something goes wrong.

## Updates {#updates}

The server updates itself: when the assistant starts, at most once every 4 hours, it checks whether a newer version is out and then starts the updater in the background, in its folder.
The updater only downloads it: the new version waits beside the installed one, as `veaf-tools.exe.staged`, and takes over at the next start of an assistant, once no other `veaf-tools.exe` is running.
Until then every running assistant keeps working on its version: replacing the executable under a running server broke its next actions (`Error -3 while decompressing data`), and up to 6.31.1 the update did exactly that.
If you keep an assistant open for days, close them all and start one again to take the update.
To turn this off, the same setting also turns off the new-version notice in the terminal: `.\veaf-tools.exe user-config --set check_updates=false`.
You can always update by hand, by running `.\veaf-tools-updater.exe` again in the tools folder: it puts a waiting version in place too, and warns you when a `veaf-tools.exe` is running — close the assistants first.

If you move the tools folder, run `.\veaf-tools.exe ai-setup` again from its new place: the assistant starts the executable by its full path.

## Another MCP-capable AI {#other-mcp-client}

`ai-setup` knows Claude Desktop, Claude Code, Codex, Antigravity, Gemini CLI, OpenCode and Cherry Studio.
The VEAF server is a standard program: any other AI that can start a **local MCP server** can use it, once declared by hand.
All of them ask for the same two facts: the **command** (the full path of `veaf-tools.exe`) and its **arguments** (`mcp`).
Most read them from a JSON file of this shape:

```json
{
  "mcpServers": {
    "veaf-mission-editor": {
      "command": "C:\\Users\\<you>\\VEAF\\tools\\veaf-tools.exe",
      "args": ["mcp"]
    }
  }
}
```

> **The backslashes are doubled**: that is the JSON rule, a single `\` is a special character there.
> Writing the path as the file explorer shows it makes the file unreadable.

Look for "MCP" in your AI's documentation: the file name changes, the two facts stay the same.
The server asks the AI to read its authoring guide before any action, but not every AI honours that request; if yours starts guessing, open the conversation with:

> "Before anything else, read the VEAF authoring guide with the `describe_authoring_guide` action, then the known limitations with `describe_known_limitations`."

### A local model {#local-model}

A model running on your graphics card (llama.cpp with `llama-server --mcp-servers-config`, for instance) has a much smaller context than an online AI: often 32 000 to 80 000 tokens.
The VEAF server has a **compact profile** for it: it serves its guide by section, reads the large files by slices, cuts any answer beyond 8 000 characters and says how to read the rest.
Add the `VEAF_MCP_PROFILE` variable to the server's declaration, next to `command` and `args`:

```json
"env": {"VEAF_MCP_PROFILE": "compact"}
```

Without it, the server answers as it answers Claude: whole, which suits an online AI and overflows a small context.
Measured on 25 November 2026 in the compact profile: a simple mission, from the empty folder to the built and checked `.miz` (one combat zone), returns about 42 000 characters to the model, that is about 21 000 tokens (JSON counts about 2 characters a token).
Add what the model writes and thinks: plan for at least 64 000 tokens of context.
An objective mission or an Open Training also reads its prompt, page by page: allow more.

#### Cherry Studio {#cherry-studio}

Cherry Studio is the chat client we use with a local model.
`ai-setup` sets up its MCP server named `veaf`, and creates it when it does not exist.

**Close Cherry Studio before you run `ai-setup`.**
Cherry keeps its servers in its database, and rewrites the links of an assistant when it saves it: a change made while it runs can be lost.
If Cherry is open, `ai-setup` says so and touches nothing.

What `ai-setup` writes into the `veaf` server:

1. the command: the full path of `veaf-tools.exe`, the one you run;
2. the argument `mcp`;
3. the variable `VEAF_MCP_PROFILE=compact`, added to the server's other variables, which stay;
4. the server active, of type `stdio`: a disabled server, for instance imported through a `cherrystudio://` link, is enabled again.

By default, `ai-setup` links the server to no Cherry assistant and unlinks none.
A Cherry assistant only sees the VEAF server when it is linked to it: name the assistant to link.

```powershell
.\veaf-tools.exe ai-setup --cherry-assistant "VEAF - édition de mission"
```

The name must be exactly the assistant's name in Cherry: capitals, accents, spaces and dash included.
Repeat the option to link several assistants; an unknown name is reported, without an error.

If you start Cherry with `--user-data-dir`, give the same folder to `ai-setup`:

```powershell
.\veaf-tools.exe ai-setup --cherry-data-dir "E:\AI\my-cherry-profile" --cherry-assistant "VEAF - édition de mission"
```

Without this option, `ai-setup` sets up the folder Cherry uses itself, usually `%APPDATA%\CherryStudio`.

To set up Cherry alone, without touching the other AI assistants on the PC, add `--only cherry`:

```powershell
.\veaf-tools.exe ai-setup --only cherry --cherry-assistant "VEAF - édition de mission"
```

With `--only cherry`, a Cherry that cannot be found is an error.
Before it writes, `ai-setup` copies the database next to itself, as `cherrystudio.sqlite.veaf-backup-<date>`, in the `Data` folder of that Cherry folder (usually `%APPDATA%\CherryStudio\Data`).
Run again with nothing to change, it writes nothing.

`ai-setup` also refuses, writing nothing, when the database does not exist (Cherry 1.x, or never started), when its tables are not the ones it knows, or when two servers are named `veaf`.
It was written and tested with Cherry Studio 2.2.3; if a newer version changes its tables, declare the server by hand in Cherry (its MCP settings, JSON import).
The portable build of Cherry keeps its database next to its executable: `ai-setup` does not find it, so declare the server there by hand.
Then start Cherry Studio again.

### The VEAF server's prompts {#mcp-prompts}

The VEAF server also offers four **prompts** (MCP prompts), one per kind of mission: *Mission one-shot* (one session), *Open Training* (a whole map), *Mission dynamique* (one Foothold-style mission: zones that change hands, a front that moves) and *Campagne persistante* (a campaign of several missions, one per evening).
A client that supports them, such as Cherry Studio, lists them in its prompt picker.
Pick one: a dialog asks for a few fields (map, era, aircraft, side…), then a short message appears in the input box.
Reread it, fix it if needed, send it: the model then loads the prompt for that kind of mission and asks you the remaining questions one by one.
An optional field left blank leaves the choice to the model.

Mind the names: the *Mission dynamique* prompt gives what the [Using the assistant](#use) section calls a persistent campaign, one mission that runs for weeks ([campaign page](PERSISTENT_CAMPAIGN.en.md)).
The *Campagne persistante* prompt chains several missions, one per evening ([multi-mission campaign](CAMPAIGN.en.md)).

Nine more prompts **change a mission that already exists**: *Ajouter une QRA*, *une zone de combat*, *un JTAC*, *un groupe au sol*, *un ravitailleur ou un AWACS*, *un FARP*, *un groupe aéronaval*, *une CAP à la demande* and *un objet statique* (a QRA, a combat zone, a JTAC, a ground group, a tanker or an AWACS, a FARP, a carrier group, an on-demand CAP, a static object).
They ask for the mission folder and a place: a name on the map ("10 km north of <town>") or DCS coordinates.
The model adds the thing, touches nothing else, then validates and builds the mission once, at the end.

The arguments are detailed on the [developer page](../developer/mission-editing-mcp.en.md#mcp-prompts).

## An AI without MCP {#no-mcp}

A chat AI in the browser cannot run a program on your PC: it does not read your mission, change it or build it.
It is still useful to **understand** and **write**: explain an option, propose a `mission.yaml` block, read an error message.
So that it does not answer from memory, give it the page that is authoritative — the [`mission.yaml` reference](../MISSION_YAML_REFERENCE.en.md), the page of the script concerned — by pasting it into the conversation or giving it its address.
Then check what it proposes with `.\veaf-tools.exe mission validate` before building: you are the one running the tools.

## Trying a pre-release (advanced) {#pre-release}

To try a **pre-release**, install it instead of the stable version by passing its tag to the updater:

```powershell
.\veaf-tools-updater.exe --tag published-v6.9.21-rc1
```

The missions the assistant creates afterwards get the same version if the `VEAF_MCP_UPDATER_TAG` variable holds that tag when the assistant starts: `$env:VEAF_MCP_UPDATER_TAG = "published-v6.9.21-rc1"`.
As long as this variable is set, the server does not update itself: it stays on the pre-release the missions get.
