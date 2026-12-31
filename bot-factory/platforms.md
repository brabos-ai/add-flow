# Platforms

How to create an agent, how agents talk, and how to change or remove one, per platform. [`setup.md`](setup.md) is the script; this file only fills in those three points. The PM uses it too when the [team changes](../roles/pm/SKILL.md#change-the-team).

The platform's own current tools and documentation win over this file. **WHEN** they differ from what is written here, **THEN** follow them and tell the user what changed.

## Any other platform

For a platform with no section below:

1. Look at the tools you have and at the platform's own documentation. Use only what they show: never invent a command, a screen or a limit.
2. Find out how to create a persistent agent (it may be called a bot, an assistant, a channel or a project), where its lasting instructions live, and how one agent sends a message to another.
3. **WHEN** you can create agents, **THEN** follow `setup.md` as usual.
4. **WHEN** you cannot create them, **THEN** use plan B in `setup.md`: ready instructions, one block per agent, and where to paste each one.
5. **WHEN** the agents cannot message each other, **THEN** tell the user before creating them: the PM and the Tech Lead depend on it. Offer another platform, or that the user carries the messages between them.

## Grok Bot

One Bot per agent. Checked on 2026-12-31 in the [Bots](https://docs.grok.com/grok-bot/bots) and [Chat and collaboration](https://docs.grok.com/grok-bot/chat-and-collaboration) documentation.

- **Create:** an existing Bot can create another one, so do it yourself. A personal Bot has no description or settings page: its first message gives it the job, so send the filled template there and ask it to remember it as lasting rules. **Plan B:** the user chooses New Bot (+), types the name, chooses Create and pastes the template as the first message.
- **Talk:** a Bot sends an asynchronous message to another Bot, which wakes up, handles it and can answer later. These messages count toward the user's usage: say so before the confirmation. Approval requests do not show in a group chat, so the user talks to each Bot in its own chat.
- **Change:** tell the Bot in its chat what changes, and ask it to remember it.
- **Remove:** deleting a Bot erases its profile, conversations, memory, routines and attachments, and cannot be undone. Hiding it keeps all of that, and it stays active. Offer to hide it first.

## Claude Duet

One channel per agent. The [help page](https://support.claude.com/en/articles/17631495-get-started-with-claude-duet) says only that there can be separate channels for different topics and that they share the same memory. The rest was observed in real use, and is not documented there. Checked on 2026-12-31. Check at that moment what your tools can do, and use the [general path](#any-other-platform) for anything missing.

- **Create:** when the user asks, you can create a channel with a name and a short topic. The topic is only a description: the channel does not take it as instructions. A new channel does not start by itself, only when a message reaches it, from the user or from another channel. So create it with the agent's name and send it one message with the links to its role and its template, the project's data and who the other agents are. It reads the links, saves the role in its own notes and answers with what it understood. **Plan B:** the user creates the channel, names it and sends that message.
- **Instructions:** a channel can have instructions of its own. Claude proposes them inside that channel, and they apply only after the user accepts them.
- **Keep the roles apart:** the memory is shared by all channels. Each agent keeps its role in the instructions or notes of its own channel, and never follows the role of another channel.
- **Talk:** you can send a message to another of the user's channels when the user asks. Messages are short, and a full template may not fit. A channel may ask the user whether it can talk directly to another one: let the user answer there.
- **Change:** send the change in the agent's own channel, and ask it to update its notes.
- **Remove:** see what the platform offers. Archive the channel, when that is possible, before thinking of deleting it.
