<p align="center">
  <img src="Images/Logo.svg" width="204" alt="Global Friendlist">
</p>

**A Classic WOTLK WoW 3.3.5 and Project Epoch social addon with a global friend list, cross-faction presence, custom ignore lists, and addon-powered /who support.**<br><sup>Not for Retail.</sup>

<h4><picture>
  <source media="(prefers-color-scheme: dark)" srcset="Images/Screenshot_1.png">
  <img alt="Global Friendlist Screenshot 1" src="Images/Screenshot_1.png" width="49%">
</picture>
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="Images/Screenshot_2.png">
  <img alt="Global Friendlist Screenshot 2" src="Images/Screenshot_2.png" width="49%">
</picture><br>

<a href="https://www.paypal.com/donate/?hosted_button_id=REDPFJ9YSQBUW">
  <img src="Images/paypal-donate-button.png" alt="Donate with PayPal" width="180" />
</a>

created by **Fragglechen**.

<p><strong><span style="color:red">Important note: Cross-faction features only work for characters who also use Global Friendlist. Characters without the addon cannot provide cross-faction online status or presence data. The same limitation applies to the addon-powered /who functionality, because normal /who is currently disabled on Project Epoch's side.</span></strong></p>

## Features

* Addon-backed global friend list with a TurtleWoW-style social layout.
* Switch between the Global Friendlist view and the original Blizzard friend list.
* Cross-faction online presence through the hidden GFL addon channel.
* Configurable presence heartbeat and offline timeout.
* Import existing Blizzard friends into the addon friend list.
* Add friends by name or directly from your current target.
* Custom ignore list view using real ignore names.
* Dungeon Ignore list with player notes.
* Dungeon Ignore context-menu entry for targets, group/raid frames, friends, guild, and chat names.
* Raid warning and warning sound when a Dungeon Ignored player is found in your party or raid.
* Optional addon-powered /who replacement based on local client data and GFL channel presence data.
* Last /who result is shown in the Who tab when opening the Social window.
* pfUI-styled buttons and tabs for the custom social interface.
* Localized texts for the supported Project Epoch client languages.

## Documentation

- [Installation](#installation)

## Installation

### Easy mode (recommended)

Use [EpochAddonUpdater](https://github.com/Fragglechen/EpochAddonUpdater).  
<sup>Or any tool that supports Git-based addon updates.</sup>

### Manual

1. [Download Global Friendlist](https://github.com/Fragglechen/GlobalFriedlist-epoch/releases/latest).
2. Extract the zip file.
3. Ensure the resulting folder is named `GlobalFriedlist-epoch`.
4. Move that folder to `[Path\To\WoW]\Interface\AddOns`.
5. Ensure the structure is `Interface\AddOns\GlobalFriedlist-epoch\GlobalFriedlist-epoch.toc`.  
   <sup>*These are all **wrong**:*  
   x `GlobalFriedlist-epoch\GlobalFriedlist-epoch\GlobalFriedlist-epoch.toc`  
   x `GlobalFriedlist-epoch-main\GlobalFriedlist-epoch.toc`  
   x `GlobalFriedlist-epoch\GlobalFriedlist-epoch-main\GlobalFriedlist-epoch.toc`
   </sup>

## Usage

* Open the normal Social window to use the Global Friendlist interface.
* Use the top subtabs to switch between **Friends**, **Ignore**, and **Dungeon Ignore**.
* Use **Add Friend** to add your current target directly or open the add-friend dialog when no player target is selected.
* Use **Ignore Player** to ignore your current target directly or open the normal ignore dialog when no player target is selected.
* Use **Dungeon Ignore** from right-click player menus to add a player with an optional note.
* Use the options button in the top-right corner of the Social window to configure addon mode, GFL /who, heartbeat, and timeout settings.

### Slash commands

* `/gfl status` - show addon mode, friend counts, presence settings, and /who status.
* `/gfl mode addon` - use the Global Friendlist view.
* `/gfl mode blizzard` - use the original Blizzard friend list view.
* `/gfl add Name` - add a player to the Global Friendlist.
* `/gfl remove Name` - remove a player from the Global Friendlist.
* `/gfl import` - import Blizzard friends into the addon friend list.
* `/gfl refresh` - refresh friend details.

### /who commands

When enabled in the options, Global Friendlist can handle `/who` through addon data.

* `/who` - list known online addon users with usable data.
* `/who Name` - search all known fields for a name or text fragment.
* `/who n-Name` - search by player name.
* `/who z-Zone` - search by zone.
* `/who c-Class` - search by class.
* `/who r-Race` - search by race.
* `/who g-Guild` - search by guild.
* `/who 20` - search by exact level.
* `/who 20-30` - search by level range.
* `/who "Stormwind City"` - search using a quoted multi-word term.

## Compatibility

### Functionality

<table>

<tr>
<td>

### Auction and Mail
<sup>Right-click/Alt+click attach</sup>

</td>
<td>

* Blizzard UI
* [aux](https://github.com/Fragglechen/aux-addon-epoch)
* [Mail](https://github.com/Fragglechen/EpochMail)

</td>
</tr>


<tr>
<td>

### Cooldown counts

</td>
<td>

* [OmniCC](https://felbite.com/addon/4773-omnicc/)
* [pfUI](https://github.com/Fragglechen/pfUI/)

</td>
</tr>


<tr>
<td>

### Social window

</td>
<td>

* Replaces and extends the Blizzard **Friends** view.
* Keeps the original **Who**, **Guild**, **Chat**, and **Raid** tabs available.
* Adds custom **Friends**, **Ignore**, and **Dungeon Ignore** subtabs.
* Can switch back to the original Blizzard friends list through the addon options or `/gfl mode blizzard`.

</td>
</tr>

<tr>
<td>

### Interface replacement

</td>
<td>

* [pfUI](https://github.com/Fragglechen/pfUI/) skin  
<sup>Manage in **pfUI Config** (`/pfui`) > **Components** > **Skins**</sup>

</td>
</tr>


<tr>
<td>

### [Rule functions]

</td>
<td>

* `Outfit()` - [ItemRack](https://github.com/Defcons/epoch-addons/releases/tag/ItemRack-v1.0) and [Outfitter](https://www.curseforge.com/wow/addons/outfitter-retrofit)
* `Wishlist()` - [AtlasLoot](https://github.com/reneas/AtlaslootProjectEpoch)

</td>
</tr>


<tr>
<td>

### T- Mog

</td>
<td>

* **Guild Bank** right-click to deposit.
* [Tmog](https://github.com/Fragglechen/Tmog-epoch).

</td>
</tr>

</table>


### Languages

Global Friendlist includes localized interface text for the supported Project Epoch client languages.

* English (enUS/enGB)
* German (deDE)
* French (frFR)
* Spanish (esES/esMX)
* Russian (ruRU)
* Chinese (zhCN/zhTW)
* Korean (koKR)



## Donations
Developing Global Friendlist is fun, but also a lot of work! Your support is hugely appreciated.  
<a href="https://www.paypal.com/donate/?hosted_button_id=REDPFJ9YSQBUW">
  <img src="Images/paypal-donate-button.png" alt="Donate with PayPal" width="180" />
</a>

<br><br>
