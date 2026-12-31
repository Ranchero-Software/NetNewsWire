# Mac Release Notes

### 7.5b7 7306 31 Dec 2026 - branch: main tag: mac-7.5b7

Added link tooltips to the article view — hover over a link to see its URL right next to the link, instead of having to look down at the bottom of the window. The Default, Evergreen, Gray, Plum, and Verdana Revival themes use this new feature
Added an optional showLinkTooltips key to theme Info.plist files — when true, links get tooltips, and the status bar and link overlay stop showing hovered links. Themes can customize the look of the tooltips
Added an [[external_link_host]] tag for themes — it’s just the host of the article’s external link
Added a Validate Feed command to the contextual menu for feeds in the sidebar — it opens the RSS or JSON Feed validator in your browser
Made the host name stand out in links shown in the status bar and link overlay
Changed the external link in the Default theme to show just the host and to look like other links
Fixed bug where pressing keys during fullscreen video — the space bar, for instance — could trigger commands such as going to the next unread article, which broke the article view
Fixed bug where timeline content could be too narrow on relaunch when the sidebar was collapsed

### 7.5b6 7305 29 Dec 2026 - branch: main tag: mac-7.5b6

Added separate settings for hiding read articles in each of Today, Starred, feeds, and folders. This replaces the old system, where each feed and folder had its own setting
Added a View > Hide Read Articles In menu — also available by clicking and holding the filter button in the toolbar. cmd-shift-H switches the setting for the place you’re in
Added a Selection Color setting to Settings > Appearance — Accent Color, Muted Accent Color, or Gray
Made the timeline use the first sentence as the title for title-less articles
Made timeline separators start at the left edge of the text
Changed the filter button in the toolbar to look turned on (though disabled) in All Unread, since it always hides read articles
Added a hint of blue to the dark mode backgrounds of the timeline and the Default theme
Made dots, instead of unread counts, the default for people new to the app
Moved Clean Up Articles below Hide Read Articles In in the View menu
Added special cases for feed images for a bunch of feeds, including Wired, The Guardian, Six Colors, and xkcd
Fixed bug where some feed images could appear too small where they didn’t need to
Fixed bug where a feed image could be blank due to being fully transparent
Fixed display of articles in NASA feeds which include the entire web page
Fixed bug where icons in links and buttons could appear at full width in the article view
Did special case for display of images in Scripting News — they appear to the right of the text when they’re beside text

### 7.5b5 7304 22 Dec 2026 - branch: main tag: mac-7.5b5

Added a Use color setting to View > Customize Toolbar… — toolbar icons are now black or white by default, and you can turn color on to use the colors you choose for each item
Made toolbar items show a background highlight on mouseover
Made the status bar off by default
Made timeline separators on by default
Made the default article text size Medium instead of Large
Decreased the left padding of timeline rows slightly

### 7.5b4 7303 22 Dec 2026 - branch: main tag: mac-7.5b4

Fix timeline separator color in dark mode

### 7.5b3 7302 22 Dec 2026 - branch: main tag: mac-7.5b3

Added new Default article theme. Added new Evergreen article theme, which is the old default. Existing users using Default will automatically switch to Evergreen. New users will get Default
New custom View > Customize Toolbar… window lets you set button style (Liquid Glass or not), background style (Translucent, Solid, Gradient), full-height sidebar, and colors for each toolbar item
Added a Sidebar Background setting to Settings > Appearance — System, Solid Gray, Nice Blue (the default), Slate, or Ink
Added an Unread Indicator setting to Settings > Timeline — Accent Color, Gray, or None
Made the selection color in the sidebar and timeline a muted version of the accent color
Made the selected sidebar item semibold
Made several small tweaks to the look of the timeline. The feed name and date now always appear above the title, so that setting has been removed
Replaced the generic icon for feeds with a colored tile showing the feed’s first letter

### 7.4.1 7257 21 Dec 2026 - branch: main tag: mac-7.4.1

Changes since 7.4:

Added a setting to Settings > Timeline — Keep selected articles when filtering. It’s on by default. When it’s off, filtering removes selected articles too, and the next article gets selected so you keep your place in the list
Stopped removing articles from the Starred smart feed as soon as they’re unstarred — they stay until you use the Clean Up command or leave the feed
Made the Clean Up command available in the Starred smart feed when there are unstarred articles to remove

### 7.4.1b2 7256 20 Dec 2026 - branch: main tag: mac-7.4.1b2

Added a setting to Settings > Timeline — Keep selected articles when filtering. It’s on by default. When it’s off, filtering removes selected articles too, and the next article gets selected so you keep your place in the list
Stopped removing articles from the Starred smart feed as soon as they’re unstarred — they stay until you use the Clean Up command or leave the feed
Made the Clean Up command available in the Starred smart feed when there are unstarred articles to remove

### 7.4.1b1 7255 19 Dec 2026 - branch: main tag: mac-7.4.1b1

Kept the selected article in the timeline and in the article view when hiding read articles, cleaning up, or marking all, above, or below as read, so you don’t lose what you’re reading or lose your place
Kept the selected article in the Starred smart feed when unstarring

### 7.4 7253 16 Dec 2026 - branch: main tag: mac-7.4

Changes since 7.3.1:

Added Miniflux syncing — sign in with a username and password or an API token. Thanks to Dave Marquard (who also does the awesome NetNewsWire themes site) for this feature!
Added a Mark as Read setting to Settings > General — manually only, when selected (the default), or when selected or scrolled past
Added marking articles read as they scroll past the top of the timeline (when that setting is on) — an article counts as scrolled past once it’s mostly under the toolbar. Undo restores everything that one stretch of scrolling marked. Articles aren’t marked while a trackpad scroll or scroller drag is still in progress, or when they scroll back into view before they would be marked
Added space after the last article when marking read on scroll, so the last articles can scroll past the top too
Made Mark All as Read remove read articles from the timeline when the read-articles filter is on — from the sidebar’s and the timeline’s contextual menus too, and when double-clicking a feed. Matches iOS
Made cleaning up the timeline (Mark All as Read with the read filter on, turning on the read filter, or the Clean Up command) remove the selected article too, if it’s read
Made undo of Mark All as Read restore the previous selection right away
Added a Share menu to the File menu — you can add keyboard shortcuts using System Settings feature for adding keyboard shortcuts to apps
Changed the Mark All as Read toolbar icon to a checkmark in a circle, so it doesn’t look so large and out-of-place with the other toolbar icons
Made unstarred articles leave the Starred smart feed right away (unless the article is selected)
Kept the open article in the Starred smart feed when it’s unstarred on another device or by a sync service
Made the timeline take focus when the sidebar is collapsed — at launch, and after Go to Today, All Unread, or Starred
Restyled the status bar — lighter, with a subtle gradient in light mode, and without the etching, shadows, grip, and divider
Stopped syncing article content to iCloud for unread articles — starred articles still sync their content. Removed the setting for it
Stopped requiring iCloud Drive when adding an iCloud account, since syncing no longer needs it
Made the article view use a high-resolution copy of the main image (via srcset) when the feed has one
Improved detection of seemingly-duplicated images, so we get less of images that appear to be shown twice (especially with Feedbin)
Made the article view show the article’s own content when Reader View fails, instead of staying on Loading…
Made the article view inspectable with Safari’s Web Inspector
Refreshed the footnote popovers, and stopped footnote buttons from shrinking or getting underlined in the default theme
Added Reader View requests and failures to the Activity and Error logs
Made Error log entries for feed download and parse errors more concise — they no longer repeat the HTTP status or feed URL, and parse errors now include the feed URL
Added support for some additional invalid-but-parseable date formats
Updated the Tiqoe Dark theme — styles for Ghost, xkcd, Cat and Girl, Atavist, ProPublica, and Daring Fireball, and article text that keeps the same line length at different font sizes
Fixed bug where clicking an inactive window to activate it could open the clicked article in the browser
Fixed bug where Reader View appeared not to work for some articles where it would have worked
Fixed bug where the article view’s top inset was wrong after showing or hiding the toolbar
Fixed bug where marking the selected article as read drew its unread indicator in blue on blue
Fixed bug where the same article in two accounts (On My Mac and iCloud, for instance) could be confused when selecting or restoring the selection
Fixed bug where some WordPress lazy-loaded images were stretched in the article view

### 7.4b6 7251 15 Dec 2026 - branch: main tag: mac-7.4b6

Lightened the status bar and removed grip and divider
Made the timeline take focus when the sidebar is collapsed — at launch, and after Go to Today, All Unread, or Starred
Fixed bug where some WordPress lazy-loaded images were stretched in the article view

### 7.4b5 7249 14 Dec 2026 - branch: main tag: mac-7.4b5

Stopped showing the feed’s image in Reader View when the web page has its own images, which avoids one of the major causes of showing the same image twice

### 7.4b4 7248 8 Dec 2026 - branch: main tag: mac-7.4b4

Stopped marking articles read on scroll while a trackpad scroll or scroller drag is still in progress, and when articles scroll back into view before they would be marked

### 7.4b3 7247 7 Dec 2026 - branch: main tag: mac-7.4b3

Made Mark All as Read remove read articles from the timeline when the read-articles filter is on — from the sidebar’s and the timeline’s contextual menus too, and when double-clicking a feed. Matches iOS
Made cleaning up the timeline (Mark All as Read with the read filter on, turning on the read filter, or the Clean Up command) remove the selected article too, if it’s read
Made undo of Mark All as Read restore the previous selection right away
Kept the open article in the Starred smart feed when it’s unstarred on another device or by a sync service
Hid the Next button after the last article in the timeline — it’s off for now
Made the article view show the article’s own content when Reader View fails, instead of staying on Loading…
Added Reader View requests and failures to the Activity and Error logs
Made Error log entries for feed download and parse errors more concise — they no longer repeat the HTTP status or feed URL, and parse errors now include the feed URL
Flattened the status bar — removed some etching and shadows
Fixed bug where the same article in two accounts (On My Mac and iCloud, for instance) could be confused when selecting or restoring the selection

### 7.4b2 7246 5 Dec 2026 - branch: main tag: mac-7.4b2

Added a Mark as Read setting to Settings > General — manually only, when selected (the default), or when selected or scrolled past
Added marking articles read as they scroll past the top of the timeline (when that setting is on) — an article counts as scrolled past once it’s mostly under the toolbar. Undo restores everything that one stretch of scrolling marked
Added space after the last article when marking read on scroll, so the last articles can scroll past the top too
Added a Next button after the last article in the timeline — it goes to the next feed or folder with unread articles. Usable via keyboard with down arrow from the last article (or tab, with keyboard navigation on), then press Return or Space. (Standard layout only)
Added a Share menu to the File menu — you can add keyboard shortcuts using System Settings feature for adding keyboard shortcuts to apps
Changed the Mark All as Read toolbar icon to a checkmark in a circle, so it doesn’t look so large and out-of-place with the other toolbar icons
Made unstarred articles leave the Starred smart feed right away (unless the article is selected)
Stopped syncing article content to iCloud for unread articles — starred articles still sync their content. Removed the setting for it
Stopped requiring iCloud Drive when adding an iCloud account, since syncing no longer needs it
Made the article view use a high-resolution copy of the main image (via srcset) when the feed has one
Improved detection of seemingly-duplicated images, so we get less of images that appear to be shown twice (especially with Feedbin)
Refreshed the footnote popovers, and stopped footnote buttons from shrinking or getting underlined in the default theme
Added support for some additional invalid-but-parseable date formats
Fixed bug where clicking an inactive window to activate it could open the clicked article in the browser
Fixed bug where Reader View didn’t work for some articles
Fixed bug where the article view’s top inset was wrong after showing or hiding the toolbar
Fixed bug where marking the selected article as read drew its unread indicator in blue on blue
Updated the Tiqoe Dark theme — styles for Ghost, xkcd, Cat and Girl, Atavist, ProPublica, and Daring Fireball, and article text that keeps the same line length at different font sizes

### 7.4b1 7245 27 Nov 2026 - branch: main tag: mac-7.4b1

Added Miniflux syncing — sign in with a username and password or an API token. Thanks to Dave Marquard (who also does the awesome NetNewsWire themes site) for this feature!
Made the article view inspectable with Safari’s Web Inspector

### 7.3.1 7242 19 Nov 2026 - branch: main tag: mac-7.3.1

Same as 7.3.1b1 — just bumped the version.

Changes since 7.3:

Fixed bug where smart feeds might not appear in the sidebar
Stopped refreshing Reddit feeds, since Reddit no longer offers RSS feeds
Renamed the feed notification setting to Notify About New Articles, in the inspector and in the sidebar’s contextual menu
Changed the Create button to Add when adding a Feedbin, NewsBlur, or Reader API account
Updated the Tiqoe Dark theme — styles for primary images, enclosures, and captions, and fixes for TechCrunch, Macworld, and the-ebook-reader articles

### 7.3.1b1 7240 18 Nov 2026 - branch: main tag: mac-7.3.1b1

Fixed bug where smart feeds might not appear in the sidebar
Stopped refreshing Reddit feeds, since Reddit no longer offers RSS feeds
Renamed the feed notification setting to Notify About New Articles, in the inspector and in the sidebar’s contextual menu
Changed the Create button to Add when adding a Feedbin, NewsBlur, or Reader API account
Updated the Tiqoe Dark theme — styles for primary images, enclosures, and captions, and fixes for TechCrunch, Macworld, and the-ebook-reader articles

### 7.3 7239 17 Nov 2026 - branch: main tag: mac-7.3

Same as 7.3b9 — just bumped the version.

Changes since 7.2.1:

Restored the status bar from NetNewsWire of Yore (NetNewsWire 1-3) pretty much exactly. Show and hide it via the View menu. Status bar includes a gear menu for various commands, a status report next to it (click to change what’s shown), current URL, and Themes menu. Clicking the progress indicator during a refresh opens the Current Activity window
Added an Appearance settings pane — appearance (system, light, or dark), sidebar text size, sidebar icons, which smart feeds to show (Today, All Unread, Starred), and the article theme and text size (moved from General)
Added a Timeline settings pane — text size, feed icons (automatic, always, or never), feed icon size, thumbnails, rows (full title with no preview, or title and preview in 1 to 6 lines), separators, fading read articles, and showing the feed name and date above the title (on by default)
Added a Grayscale icons setting to Settings > Appearance — for feed icons and author avatars (article thumbnails stay in color)
Made separators a regular setting (it was a hidden preference) — your existing choice carries over
Reorganized the View menu into sections — sidebar, timeline, status bar, and toolbar
Added a Themes Gallery command to the Help menu, and renamed Discourse Forum to NetNewsWire Forum
Made the main window’s split view dividers a little darker in light mode
Added article thumbnails to the timeline — choose large or small in Settings > Timeline. Default is none. (Works in standard layout but not column layout)
Made rows fit their content (variable row heights) in the timeline
Made timeline rows always show the author or feed name, instead of leaving that spot empty
Fixed bug where the last article in the timeline had a separator below it
Added support for enclosures and Media RSS
Added enclosures to the article view — you can see images from Mastodon feeds, play an MP3 or video, etc.
Made YouTube enclosures play in the privacy-enhanced YouTube player (youtube-nocookie.com)
Made the article view show plain text or media:description when an article has no HTML content
Used an item’s only Gravatar as its author’s avatar, even when the author name is a username
Made image downloading kinder to servers — honors Retry-After, waits after errors, and limits downloads to two at a time per host
Added Gray theme — inspired by newsprint design but not meant to be a literal copy
Added Plum theme — uses the same layout as the Gray theme but with color
Added [[primary_media]] and [[enclosures]] tags for themes — primary_media is the article’s main image, video, or audio from the feed, when the article’s HTML doesn’t already include it
Allowed themes to include a template7.3.html file, which is used in 7.3 and later instead of template.html
Added an optional grayscaleIcon key to theme Info.plist files — when true, the feed icon or author avatar in the article view is grayscale. The Gray theme uses this new feature
Updated the built-in themes to use [[primary_media]] and [[enclosures]]
Added netnewswire, feed, feeds, and x-netnewswire-feed as allowed link schemes in the article view — so clicking a link to install a theme (for instance) works
Fixed extra vertical space in MacRumors articles
Fixed inline footnotes in FreshRSS articles
Fixed embedded YouTube videos (and other iframes) not loading on sites that use Optimole lazy loading
Fixed blog.rust-lang.org articles — JavaScript is turned off for them, and their noscript content is shown
Fixed footnote popover positioning near the edge of the article view and after resizing the window on Duo
Fixed bug where deleting a feed could remove the wrong row (usually the next row) from the sidebar
Fixed bug where restoring with no article selected, then clicking an article, would auto-scroll the article view
Fixed bug where double-clicking an article in an inactive window could open the wrong article
Made double-clicking an article in an inactive window mark it as read

### 7.3b9 7237 16 Nov 2026 - branch: main tag: mac-7.3b9

Added Open Themes Folder and Open Themes Gallery commands to the bottom of the themes menu in the status bar
Added a Themes Gallery command to the Help menu, and renamed Discourse Forum to NetNewsWire Forum
Made the filename of an audio enclosure a link — it’s underlined in the Default, Gray, Plum, and Verdana Revival themes
Fixed duplicate images in brettterpstra.com articles
Skipped Blogger’s tiny thumbnail as an article’s primary image
Allowed thumbnail downloading in Low Data Mode
Made the activity log show every thumbnail download (not just failures), with the feed name and article title
Fixed bug where double-clicking an article in an inactive window could open the wrong article
Made double-clicking an article in an inactive window mark it as read

### 7.3b8 7235 11 Nov 2026 - branch: main tag: mac-7.3b8

Added Gray theme — inspired by newsprint design but not meant to be a literal copy
Added Plum theme — uses the same layout as the Gray theme but with color
Added an optional grayscaleIcon key to theme Info.plist files — when true, the feed icon or author avatar in the article view is grayscale. The Gray theme uses this new feature
Fixed a crash in the timeline (too many layout passes) caused by row-height measurement mixing up same articles from different accounts
Fixed bug where deleting a feed could remove the wrong row (usually the next row) from the sidebar
Fixed bug where restoring with no article selected, then clicking an article, would auto-scroll the article view

### 7.3b7 7234 9 Nov 2026 - branch: main tag: mac-7.3b7

Make image cache eviction less aggressive, which should fix a loop where images get evicted, re-cached, evicted, re-cached, etc. (See this Discourse forum post <https://discourse.netnewswire.com/t/favicons-disappear-in-7-3b3/481>.)

### 7.3b6 7233 9 Nov 2026 - branch: main tag: mac-7.3b6

Added a Grayscale icons setting to Settings > Appearance — for feed icons and author avatars (article thumbnails stay in color)
Made Feed Name and Date Above Title the default in the timeline
Put the date above the thumbnail when small thumbnails and Feed Name and Date Above Title are both on
Made timeline rows always show the author or feed name, instead of leaving that spot empty
Limited articles with no title to four lines when rows show the full title with no preview
Added [[primary_media]] and [[enclosures]] tags for themes — primary_media is the article’s main image, video, or audio from the feed, when the article’s HTML doesn’t already include it
Allowed themes to include a template7.3.html file, which is used in 7.3 and later instead of template.html
Updated the built-in themes to use [[primary_media]] and [[enclosures]]
Skipped enclosure images that are the same as the feed image (as with Letters from an American), so they don’t become redundant thumbnails or primary images
Skipped primary images for microblog-style (Mastodon, etc.) posts — their images appear with the enclosures at the bottom
Used media:thumbnail as a fallback when an article has no other images (as with Wired)
Picked the widest image when Guardian image enclosures differ only by width
Fixed duplicate images in Engadget articles
Fixed embedded YouTube videos (and other iframes) not loading on sites that use Optimole lazy loading
Fixed blog.rust-lang.org articles — JavaScript is turned off for them, and their noscript content is shown
Used an item’s only Gravatar as its author’s avatar, even when the author name is a username

### 7.3b5 7232 7 Nov 2026 - branch: main tag: mac-7.3b5

Added an Appearance settings pane — appearance (system, light, or dark), sidebar text size, sidebar icons, which smart feeds to show (Today, All Unread, Starred), and the article theme and text size (moved from General)
Added a Timeline settings pane — text size, feed icons (automatic, always, or never), feed icon size, thumbnails, rows (full title with no preview, or title and preview in 1 to 6 lines), separators, fading read articles, and showing the feed name and date above the title
Moved the Thumbnails setting from the View menu to Settings > Timeline
Made rows fit their content (variable row heights) in timeline
Made separators a regular setting (it was a hidden preference) — your existing choice carries over
Gave the status bar a crisper top edge, a deeper gradient, and an etched, higher-contrast divider grip
Made the main window’s split view dividers a little darker in light mode

### 7.3b4 7229 6 Nov 2026 - branch: main tag: mac-7.3b4

Made small thumbnails fill the space (aspect fill) — images are cropped from the sides and bottom, never the top, so faces and other important parts are more likely to stay in view
Gave large thumbnails rounded corners, to match small thumbnails and feed icons
Removed the background color behind thumbnails, and added a faint placeholder color that shows until a thumbnail loads
Fixed footnote popover positioning near the edge of the article view and after resizing the window on Duo
Fixed bug where the last article in the timeline had a separator below it (when separators are turned on via the hidden preference)

### 7.3b3 7227 3 Nov 2026 - branch: main tag: mac-7.3b3

Added support for enclosures and Media RSS
Added enclosures to the article view (at the bottom) — you can see images from Mastodon feeds, play an MP3, etc.
Made YouTube enclosures play in the privacy-enhanced YouTube player (youtube-nocookie.com)
Made the article view show plain text or media:description when an article has no HTML content
Made image downloading kinder to servers — honors Retry-After, waits after errors, and limits downloads to two at a time per host
Reorganized the View menu into sections — sidebar, timeline, status bar, and toolbar
Added article thumbnails to the timeline — choose View > Thumbnails to pick large or small. Default is none. (Works in standard layout but not column layout)

### 7.3b2 7226 22 Oct 2026 - branch: main tag: mac-7.3b2

Fixed a crash at midnight when the status bar is showing
Added the last-refresh time to the status bar, and made it the default
Changed the status bar to use a shorter date format
Added Refresh and Show/Hide Sidebar commands to the status bar gear menu
Made clicking the progress indicator in the status bar open the Current Activity window (as in NetNewsWire of Yore)
Fixed bug where the status bar divider might drift from the split view divider
Fixed inline footnotes in FreshRSS articles
Added netnewswire, feed, feeds, and x-netnewswire-feed as allowed link schemes in the article view — so clicking a link to install a theme (for instance) works

### 7.3b1 7225 20 Oct 2026 - branch: main tag: mac-7.3b1

Restored the status bar from NetNewsWire of Yore (NetNewsWire 1-3). Show and hide it via the View menu
Fixed extra vertical space in MacRumors articles

### 7.2.1 7224 19 Oct 2026 - branch: main tag: mac-7.2.1

Same as 7.2.1b1 — just bumped the version.

Changes since 7.2:

Fixed bug where navigated-to row, in column layout, might appear under column headers
Fixed bug where scroller hiding/showing could mess up sidebar layout
Added magnet as an allowed link scheme

### 7.2.1b1 7223 18 Oct 2026 - branch: main tag: mac-7.2.1b1

Fixed bug where navigated-to row, in column layout, might appear under column headers
Fixed bug where scroller hiding/showing could mess up sidebar layout
Added magnet as an allowed link scheme

### 7.2 7222 14 Oct 2026 - branch: main tag: mac-7.2

Changes since 7.2b4:

Fixed column view bug where next-unread could scroll to a row that’s hidden under the column headers

Changes since 7.1.5:

Added unread count display setting — show the count, show a dot, or hide it — which applies to the Dock icon badge, window title, and sidebar
Added column layout for the timeline — choose View > Use Column Layout
Expanded View > Sort Articles By with more options (works with standard and column layouts)
Made timeline sorting per window instead of one setting for the whole app
Made the Add Feed sheet start with the folder or account selected in the sidebar
Changed the message for adding a feed that’s already added to include the name of the folder (or folders)
Fixed bug where YouTube embeds in articles showed an error instead of playing
Fixed bug where embedded videos with no set height — such as Inoreader’s YouTube player — collapsed to a short strip
Fixed extra whitespace at the end of Slashdot articles and paragraphs running together
Fixed parsing of RSS feed titles when a feed contains a textinput section (Slashdot, for instance)
Added support for the instapaper_ignore class — elements marked with it are now removed from articles
Changed tabs in pre and code elements in articles to display as four spaces
Improved finding feeds in a page by skipping links to PDFs, movies, and other files that can’t be feeds
Changed finding a feed to use the redirected-to URL
Sped up Today and unread count queries
Added up to 500 characters of the HTTP error response body to Error Log entries
Fixed bug where the sidebar could reopen with no width when it had been collapsed in 7.1.x
Fixed a memory leak when closing a main window
Fixed a possible crash when the sidebar or timeline had no visible rows
Changed sorting by title and by feed to sort numbers by value — “Episode 2” comes before “Episode 10”
Added support for Substack-style footnotes
Improved CJK text rendering in the article view by adding text-autospace
Fixed horizontal overflow of WordPress Math blocks and SVGs in the Tiqoe Dark theme
Improved font sizing and fixed superscript orphans in table cells in the Tiqoe Dark theme

### 7.2b4 7221 11 Oct 2026 - branch: main tag: mac-7.2b4

Fixed bug where embedded videos with no set height — such as Inoreader’s YouTube player — collapsed to a short strip

### 7.2b3 7220 10 Oct 2026 - branch: main tag: mac-7.2b3

Fixed the Settings layout on macOS 15
Added Spanish translations for Settings and the Sort Articles By menu
Made each Settings pane size itself to fit, for languages that need more room
Fixed bug where the sidebar could reopen with no width when it had been collapsed in 7.1.x
Fixed a memory leak when closing a main window
Fixed a possible crash when the sidebar or timeline had no visible rows
Changed sorting by title and by feed to sort numbers by value — “Episode 2” comes before “Episode 10”
Improved finding feeds in a page by skipping links to X, Twitter, Facebook, and Instagram, and links to files with uppercase extensions or URL queries (such as .PDF or .jpg?w=600)
Fixed bug where some sites with “youtube” in their names were treated as YouTube
Fixed Slashdot feed detection (for Slashdot special cases) when the feed comes through a proxy such as FeedBurner
Changed VoiceOver to say “unread” for sidebar unread counts shown as dots

### 7.2b2 7219 7 Oct 2026 - branch: main tag: mac-7.2b2

Added support for Substack-style footnotes
Improved CJK text rendering in the article view by adding text-autospace
Fixed horizontal overflow of WordPress Math blocks and SVGs in the Tiqoe Dark theme

### 7.2b1 7217 6 Oct 2026 - branch: main tag: mac-7.2b1

Added unread count display setting — show the count, show a dot, or hide it — which applies to the Dock icon badge, window title, and sidebar
Added column layout for the timeline — choose View > Use Column Layout
Expanded View > Sort Articles By with more options (works with standard and column layouts)
Made timeline sorting per window instead of one setting for the whole app
Made the Add Feed sheet start with the folder or account selected in the sidebar
Changed the message for adding a feed that’s already added to include the name of the folder (or folders)
Fixed bug where YouTube embeds in articles showed an error instead of playing
Fixed extra whitespace at the end of Slashdot articles and paragraphs running together
Fixed parsing of RSS feed titles when a feed contains a textinput section (Slashdot, for instance)
Added support for the instapaper_ignore class — elements marked with it are now removed from articles
Changed tabs in pre and code elements in articles to display as four spaces
Improved finding feeds in a page by skipping links to PDFs, movies, and other files that can’t be feeds
Changed finding a feed to use the redirected-to URL
Improved font sizing and fixed superscript orphans in table cells in the Tiqoe Dark theme
Sped up Today and unread count queries
Added up to 500 characters of the HTTP error response body to Error Log entries

### 7.1.5 7216 29 Sep 2026 - branch: release/macos-7.1.5 tag: mac-7.1.5

Fixed bug introduced in 7.1.4 where the app wouldn’t ask for notifications permission on launch, which meant no unread count in the Dock icon for new users

### 7.1.4 7214 20 Sep 2026 - branch: main tag: mac-7.1.4

Same as 7.1.4b3.

Changes since 7.1.3:

Fixed bug where read and starred statuses could stop syncing once more than 999 of them were queued (Feedbin, Feedly, NewsBlur, Reader API)
Kept syncing read and starred statuses even when sending article content fails
Kept fetching articles after an error sending statuses, and kept sending the rest of the statuses after one batch of them fails
Stopped repeatedly reauthorizing a Feedly token the server has rejected
Fixed bug where some FreshRSS, BazQux, Inoreader, and The Old Reader articles could never be marked read or starred on the server
Fixed bug where a feed could disappear during syncing when its folder is missing locally (Feedbin and Reader API)
Fixed bug where syncing could skip some folders (Feedbin and Reader API)
Fixed bug where an interrupted sync could cause articles to be skipped (Feedbin and Reader API)
Fixed bug where dates from servers could fail to parse under some system languages
Fixed bug where iCloud syncing could stall on a batch the server considers too large
Fixed potential hangs in iCloud syncing
Made push-triggered iCloud syncing work even when notifications aren’t authorized
Showed errors in the Error Log when the database can’t be read or written
Fixed bug where a site asking the app to slow down (429 responses) could slow down refreshing for other sites with similar names
Sped up openrss.org feeds — the app now fetches one feed an hour instead of one feed every 10 hours
Fixed bug where the first refresh after launching could be skipped
Fixed potential hangs while refreshing
Fixed bug where a feed in On My Mac could fail to update after refreshing
Stopped the article view from storing cookies and other website data on disk — feed content now runs in a private-browsing-like session
Recovered from WebKit content-process termination, so articles no longer come up blank after the system reclaims the web views
Made it so it will download article themes from http and https URLs only, with a maximum download size
Fixed bug where exported OPML could contain characters that make the file invalid
Fixed bug where renaming an account in Preferences lost keyboard focus after each keystroke
Trimmed spaces from the username when adding a Feedbin or NewsBlur account
Fixed Dinosaurs bugs where sorting lost the selection and where Delete could remove the wrong feeds
Disabled JavaScript for Slashdot, regardless of the setting, due to dickovers
Fixed crash that could happen when the app was moved after macOS had run it from a quarantined location, such as the Downloads folder

### 7.1.4b3 7212 18 Sep 2026 - branch: main tag: mac-7.1.4b3

Disabled JavaScript for Slashdot, regardless of the setting, due to dickovers
Fixed crash that could happen when the app was moved after macOS had run it from a quarantined location, such as the Downloads folder

### 7.1.4b2 7211 17 Sep 2026 - branch: main tag: mac-7.1.4b2

Fixed bug where read and starred statuses could stop syncing once more than 999 of them were queued (Feedbin, Feedly, NewsBlur, Reader API)
Kept syncing read and starred statuses even when sending article content fails
Kept fetching articles after an error sending statuses, and kept sending the rest of the statuses after one batch of them fails
Stopped repeatedly reauthorizing a Feedly token the server has rejected
Fixed bug where some FreshRSS, BazQux, Inoreader, and The Old Reader articles could never be marked read or starred on the server
Fixed bug where a feed could disappear during syncing when its folder is missing locally (Feedbin and Reader API)
Fixed bug where syncing could skip some folders (Feedbin and Reader API)
Fixed bug where an interrupted sync could cause articles to be skipped (Feedbin and Reader API)
Fixed bug where dates from servers could fail to parse under some system languages
Fixed bug where iCloud syncing could stall on a batch the server considers too large
Fixed potential hangs in iCloud syncing
Made push-triggered iCloud syncing work even when notifications aren’t authorized
Showed errors in the Error Log when the database can’t be read or written
Fixed bug where a site asking the app to slow down (429 responses) could slow down refreshing for other sites with similar names
Sped up openrss.org feeds — the app now fetches one feed an hour instead of one feed every 10 hours
Fixed bug where the first refresh after launching could be skipped
Fixed potential hangs while refreshing
Fixed bug where a feed in On My Mac could fail to update after refreshing
Stopped the article view from storing cookies and other website data on disk — feed content now runs in a private-browsing-like session
Recovered from WebKit content-process termination, so articles no longer come up blank after the system reclaims the web views
Made it so it will download article themes from http and https URLs only, with a maximum download size
Fixed bug where exported OPML could contain characters that make the file invalid
Fixed bug where renaming an account in Preferences lost keyboard focus after each keystroke
Trimmed spaces from the username when adding a Feedbin or NewsBlur account
Fixed Dinosaurs bugs where sorting lost the selection and where Delete could remove the wrong feeds

### 7.1.4b1 7209 26 Aug 2026 - branch: main tag: mac-7.1.4b1

Fixed bug where article text could overlap the article’s top image in some feeds, including Gear Patrol’s

### 7.1.3 7207 19 Aug 2026 — branch: main tag: mac-7.1.3

Changes since 7.1.2:

Overhauled Feedly syncing to prevent too-many-requests that could get users temporarily banned
Fixed the Feedly mark-as-read backlog that could grow forever and re-send the same statuses
Fixed Feedly folder and feed bugs — renaming a folder during a refresh could delete it, restoring a deleted folder restored nothing, a failed move could leave a feed in two folders, same-named folders collapsed into one, and right-to-left and untitled feed names were rewritten every sync
Fixed bug where a Feedly feed the server no longer knows about could never be deleted
Made Feedly sign-in and token refresh more robust — canceling on the consent page no longer shows an error, expired tokens refresh reliably, and removing the account always removes its tokens from the Keychain
Used the published dates Feedly reports for articles, so a newly added feed’s archive is no longer dated all today
Paused Reader API syncing when the server reports too many requests, honoring its retry time — and Inoreader additionally conserves its API quota by skipping status downloads when near its daily limit
Sent queued article statuses for Inoreader on every status sync, so read and starred changes no longer wait out the quota throttle
Fixed folder creation for Reader API accounts (FreshRSS, BazQux, The Old Reader) — new folders no longer disappear before a feed makes them real on the server
Fixed Reader API article ID encoding that could make article downloads fail
Used conditional GET for Reader API tag and subscription lists
Posted real errors to the Error Log from Reader API status syncing, and kept an unread fetch failure from skipping the starred fetch
Fixed bug where article titles, author names, and feed names from FreshRSS could show full-width versions of & < >
Fixed NewsBlur folder syncing aborting on a missing folder, applied server-side feed updates, and preserved locally edited feed names
Checked iCloud account status before syncing — feeds still refresh, without repeated error alerts, while iCloud is unavailable (such as when new Terms and Conditions need accepting, which now shows a clear message), and syncing resumes automatically when iCloud comes back
Fixed bug where an iCloud feed moved between folders could disappear until the destination folder synced
Fixed iCloud sync progress leaks that left the Refresh button and menu item wrongly disabled
Fixed bugs in Feedbin, Feedly, NewsBlur, and Reader API accounts where a status refresh could briefly revert just-made read and starred changes
Fixed bug where sending an article’s read status could delete its queued starred status
Made statuses queued when the app was killed get sent at next launch
Fixed bug where a feed could show a phantom unread count that came back after reading articles in other feeds
Fixed bug where feeds could lose their names and display as Untitled
Preserved custom feed titles from imported OPML across refreshes
Repaired a feed’s stored ID when a sync service reports a different authoritative one
Allowed accounts with the same username on different servers
Showed the account name and type in sync error messages, and stopped showing sync decoding errors as theme import errors
Dropped unhelpful recovery suggestions from error alerts that have no recovery options
Made feed and sync requests wait for connectivity instead of failing when the network isn't ready, such as right after waking from sleep
Stopped skipping feeds on the next refresh when the previous attempt failed with a connectivity error
Stopped caching failed downloads, so retrying a feed right after a timeout tries the network instead of reporting the feed not found
Fixed bug where a download callback that started a new download of the same URL was silently dropped
Used a browser user-agent string for image and theme downloads
Fixed bug where finishing a refresh could wrongly complete unrelated Activity Log activities, such as an in-progress feed subscribe
Fixed feed discovery bugs caused by slashes in unquoted HTML attribute values
Added a feed-finding special case for relay.fm/blog
Simplified the Safari extension — it sends the page URL and NetNewsWire does all feed discovery, and the toolbar button works without reloading the page
Supported Atom xml:base for resolving relative URLs
Extracted the article body from feeds that put a full HTML page in an article
Kept the current article in the timeline, and kept it selected, when the timeline updates and the sidebar selection hasn’t changed
Fixed bug where feed-list changes could drop read articles from the timeline before it was time to drop them
Updated smart feed unread counts on app activation and at the day change
Skipped expanded folders when going to the next unread, matching iOS
Removed punctuation and symbols when indexing search text, so words in curly quotes (for instance) are findable
Cleared undo stacks on all windows after dragging feeds in the sidebar, so a stale undo can’t misfire
Fixed sidebar cells laid out with a stale width
Improved contrast for the star icon in the smart feeds list
Fixed bug where an article updated during a refresh could reload the article view and reset the scroll position
Stopped scrolling from carrying over to the next article when switching articles mid-scroll
Fixed text selection in a footnote within a footnote
Fixed mailto links that were already percent-encoded showing a literal %20 in the subject line
Removed the system-generated Back and Forward commands from the article view contextual menu
Preserved the aspect ratio of fixed-size iframes when the article width shrinks them
Hid Mailchimp newsletter social icon walls and social-share icon blocks whose unsized SVG icons rendered at full width
Sized inline SVG icons that depend on stripped stylesheets — Tailwind classes and Material for MkDocs markup
Zeroed negative side margins on tables so they stay inside the article
Kept absolutely positioned feed content from escaping the article body and overlapping the title
Hid the Slashdot discussion iframe that showed a cookie-consent banner in the article view
Declared UTF-8 in the HTML written to the pasteboard when copying
Passed any selected HTML to MarsEdit and Micro.blog instead of plain text only
Restored full screen window state across launches
Made sure the toolbar is showing when moving focus to the search field
Enabled toolbar items in Text Only mode
Added Clean Up to the global keyboard shortcuts so the keyboard shortcut fires reliably
Fixed Handoff showing “No selection” after the source device was locked
Switched to the current standard Sparkle framework for software updates — fixes the “Updater.app is damaged” error on macOS 27 betas and the “org.sparkle-project.Downloader” warning

### 7.1.3b5 7206 16 Aug 2026 — branch: main tag: mac-7.1.3b5

Fixed bug where feeds could lose their names and display as Untitled

### 7.1.3b4 7205 11 Aug 2026 — branch: main tag: mac-7.1.3b4

Fixed bug where a feed could show a phantom unread count that came back after reading articles in other feeds
Made feed and sync requests wait for connectivity instead of failing when the network isn't ready, such as right after waking from sleep
Stopped skipping feeds on the next refresh when the previous attempt failed with a connectivity error
Hid the Slashdot discussion iframe that showed a cookie-consent banner in the article view

### 7.1.3b3 7204 10 Aug 2026 — branch: main tag: mac-7.1.3b3

Fixed bug where article titles, author names, and feed names from FreshRSS could show full-width versions of & < >

### 7.1.3b2 7202 7 Aug 2026 — branch: main tag: mac-7.1.3b2

Switched to the current standard Sparkle framework for software updates — fixes the “Updater.app is damaged” error on macOS 27 betas and the “org.sparkle-project.Downloader” warning
Fixed bug where an article updated during a refresh could reload the article view and reset the scroll position
Fixed bug where finishing a refresh could wrongly complete unrelated Activity Log activities, such as an in-progress feed subscribe
Stopped caching failed downloads, so retrying a feed right after a timeout tries the network instead of reporting the feed not found
Fixed bug where a download callback that started a new download of the same URL was silently dropped
Removed the system-generated Back and Forward commands from the article view contextual menu

### 7.1.3b1 7200 3 Aug 2026 - branch: main tag: mac-7.1.3b1

Overhauled Feedly syncing to prevent the request floods that could get users temporarily banned — syncing pauses when Feedly reports rate limiting, fetches only what changed since the last sync, caps article downloads per refresh, and directly refreshes a few feeds each sync to backfill articles missing from Feedly’s aggregate stream
Fixed the Feedly mark-as-read backlog that could grow forever and re-send the same statuses — sent statuses are recorded as they succeed, and statuses Feedly can no longer accept (articles past its 31-day marker limit) are dropped
Used the published dates Feedly reports for articles, so a newly added feed’s archive is no longer dated all today
Fixed Feedly folder and feed bugs — renaming a folder during a refresh could delete it, restoring a deleted folder restored nothing, a failed move could leave a feed in two folders, same-named folders collapsed into one, and right-to-left and untitled feed names were rewritten every sync
Made Feedly sign-in and token refresh more robust — canceling on the consent page no longer shows an error, expired tokens refresh reliably, and removing the account always removes its tokens from the Keychain
Fixed bug where a Feedly feed the server no longer knows about could never be deleted
Paused Reader API syncing when the server reports too many requests, honoring its retry time — and Inoreader additionally conserves its API quota by skipping status downloads when near its daily limit
Sent queued article statuses for Inoreader on every status sync, so read and starred changes no longer wait out the quota throttle
Fixed folder creation for Reader API accounts (FreshRSS, BazQux, The Old Reader) — new folders no longer disappear before a feed makes them real on the server
Fixed Reader API article ID encoding that could make article downloads fail
Used conditional GET for Reader API tag and subscription lists
Posted real errors to the Error Log from Reader API status syncing, and kept an unread fetch failure from skipping the starred fetch
Fixed NewsBlur folder syncing aborting on a missing folder, applied server-side feed updates, and preserved locally edited feed names
Checked iCloud account status before syncing — feeds still refresh, without repeated error alerts, while iCloud is unavailable (such as when new Terms and Conditions need accepting, which now shows a clear message), and syncing resumes automatically when iCloud comes back
Fixed bug where an iCloud feed moved between folders could disappear until the destination folder synced
Fixed iCloud sync progress leaks that left the Refresh button and menu item wrongly disabled
Fixed bugs in Feedbin, Feedly, NewsBlur, and Reader API accounts where a status refresh could briefly revert just-made read and starred changes
Fixed bug where sending an article’s read status could delete its queued starred status
Made statuses queued when the app was killed get sent at next launch
Repaired a feed’s stored ID when a sync service reports a different authoritative one
Allowed accounts with the same username on different servers
Showed the account name and type in sync error messages, and stopped showing sync decoding errors as theme import errors
Dropped unhelpful recovery suggestions from error alerts that have no recovery options
Fixed feed discovery bugs caused by slashes in unquoted HTML attribute values
Supported Atom xml:base for resolving relative URLs
Preserved custom feed titles from imported OPML across refreshes
Added a feed-finding special case for relay.fm/blog
Extracted the article body from feeds that put a full HTML page in an article
Simplified the Safari extension — it sends the page URL and NetNewsWire does all feed discovery, and the toolbar button works without reloading the page
Used a browser user-agent string for image and theme downloads
Removed punctuation and symbols when indexing search text, so words in curly quotes (for instance) are findable
Kept the current article in the timeline, and kept it selected, when the timeline updates and the sidebar selection hasn’t changed
Fixed bug where feed-list changes could drop read articles from the timeline before it was time to drop them
Updated smart feed unread counts on app activation and at the day change
Skipped expanded folders when going to the next unread, matching iOS
Cleared undo stacks on all windows after dragging feeds in the sidebar, so a stale undo can’t misfire
Fixed sidebar cells laid out with a stale width
Improved contrast for the star icon in the smart feeds list
Stopped scrolling from carrying over to the next article when switching articles mid-scroll
Preserved the aspect ratio of fixed-size iframes when the article width shrinks them
Hid Mailchimp newsletter social icon walls and social-share icon blocks whose unsized SVG icons rendered at full width
Sized inline SVG icons that depend on stripped stylesheets — Tailwind classes and Material for MkDocs markup
Zeroed negative side margins on tables so they stay inside the article
Kept absolutely positioned feed content from escaping the article body and overlapping the title
Fixed text selection in a footnote within a footnote
Fixed mailto links that were already percent-encoded showing a literal %20 in the subject line
Declared UTF-8 in the HTML written to the pasteboard when copying
Passed any selected HTML to MarsEdit and Micro.blog instead of plain text only
Restored full screen window state across launches
Made sure the toolbar is showing when moving focus to the search field
Enabled toolbar items in Text Only mode
Added Clean Up to the global keyboard shortcuts so the keyboard shortcut fires reliably
Fixed Handoff showing “No selection” after the source device was locked

### 7.1.2 7113 2 Aug 2026 - branch: main tag: mac-7.1.2

Changes since 7.1.1:

Fixed bug where code inside a quoted attribute value (such as a `srcset` media query containing `>=`) could appear in place of the article summary in the timeline
Fixed bug where a title containing a “<” that didn’t begin an HTML tag was truncated
Made `<abbr>` and other attributed title tags — including tags with uppercase letters — render as text instead of raw markup (in article titles)
Fixed bug where zero-width joiner entities (`&zwj;` and `&zwnj;`) weren’t decoded
Fixed bug where iframes (such as Apple Podcasts embeds) with a unit in the height attribute were sized incorrectly
Prevented article web content from navigating away, via JavaScript, to a full webpage in the detail view
Made the reader view toolbar button the right size by switching to an SF Symbol
Fixed bug where the Next Unread button was enabled when the only unread article was the one already selected
Fixed bug where scrollbars set to always show would disappear during live resize
Kept the article’s left edge stable when a scrollbar appears or disappears
Fixed bug where Reader API accounts (like FreshRSS) could stop syncing — authentication tokens are now refreshed as needed, and a refresh continues even when sending article statuses fails
Stopped waiting for an initial refresh to finish before closing the add-account sheet — the account appears right away
Restored human-readable CloudKit error messages
Used a WebKit user-agent string (with NetNewsWire as the app name) for web content shown in the app
Made updating unread counts for folders more efficient — coalesce calculations instead of once per feed
Fixed bug where arrowing up to the top of the timeline left the top article half hidden under the toolbar — and the similar bug where arrowing down could overshoot the last article
Fixed bug where subscribing in a Feedly account using a home page URL sometimes failed to find the feed — when Feedly search comes up empty, the app now finds the feed itself and tries again
Fixed double border around the accounts list in the Accounts pane of Settings

Changes in this build:

Added a special case for blog.naver.com to Reader View

### 7.1.2b2 7111 25 July 2026 — branch: main tag: mac-7.1.2b2

Made updating unread counts for folders more efficient — coalesce calculations instead of once per feed
Fixed bug where arrowing up to the top of the timeline left the top article half hidden under the toolbar — and the similar bug where arrowing down could overshoot the last article
Fixed bug where subscribing in a Feedly account using a home page URL sometimes failed to find the feed — when Feedly search comes up empty, the app now finds the feed itself and tries again
Fixed double border around the accounts list in the Accounts pane of Settings

### 7.1.2b1 7109 24 July 2026 — branch: main tag: mac-7.1.2b1

Fixed bug where code inside a quoted attribute value (such as a `srcset` media query containing `>=`) could appear in place of the article summary in the timeline
Fixed bug where a title containing a “<” that didn’t begin an HTML tag was truncated
Made `<abbr>` and other attributed title tags — including tags with uppercase letters — render as text instead of raw markup (in article titles)
Fixed bug where zero-width joiner entities (`&zwj;` and `&zwnj;`) weren’t decoded
Fixed bug where iframes (such as Apple Podcasts embeds) with a unit in the height attribute were sized incorrectly
Prevented article web content from navigating away, via JavaScript, to a full webpage in the detail view
Made the reader view toolbar button the right size by switching to an SF Symbol
Fixed bug where the Next Unread button was enabled when the only unread article was the one already selected
Fixed bug where scrollbars set to always show would disappear during live resize
Kept the article’s left edge stable when a scrollbar appears or disappears
Fixed bug where Reader API accounts (like FreshRSS) could stop syncing — authentication tokens are now refreshed as needed, and a refresh continues even when sending article statuses fails
Stopped waiting for an initial refresh to finish before closing the add-account sheet — the account appears right away
Restored human-readable CloudKit error messages
Used a WebKit user-agent string (with NetNewsWire as the app name) for web content shown in the app

### 7.1.1 7108 30 June 2026 — branch: main tag: mac-7.1.1

Changes since 7.1:

Handled Reddit’s new rate limiting (one feed per minute) by refreshing just one Reddit feed — the least-recently-checked one — per refresh session
Stopped scaling up small feed images — the blurriness is worse than the smallness
Fixed bug where transparent pixels in a feed icon were counted as black when picking a background color

### 7.1.1b1 7107 28 June 2026 — branch: main tag: mac-7.1.1b1

Handled Reddit’s new rate limiting (one feed per minute) by refreshing just one Reddit feed — the least-recently-checked one — per refresh session
Stopped scaling up small feed images — the blurriness is worse than the smallness
Fixed bug where transparent pixels in a feed icon were counted as black when picking a background color

### 7.1 7106 25 June 2026 — branch: main tag: mac-7.1

Changes since 7.0.6:

Added Activity Log window — shows what the app has been doing <https://netnewswire.com/help/activity-log.html>
Added Current Activity window — shows what the app is doing right now <https://netnewswire.com/help/current-activity.html>
Added Account Stats window — shows per-account article and status counts and database sizes, plus a Vacuum Databases button <https://netnewswire.com/help/account-stats.html>
Added Dinosaurs window — lists feeds that haven’t updated in n months (with a text field where you specify n) <https://netnewswire.com/help/dinosaurs.html>
Started deleting feeds and folders optimistically from iCloud — sidebar updates immediately instead of waiting for the server
Fixed a memory use issue with marking read/unread/starred/unstarred
Made timeline scrolling faster and smoother
Fixed bug where iCloud feed renames could fail on transient network errors — they’re now retried
Started backing off Feedly status sync to 30 minutes between checks when the last sync had no changes
Stopped feed refreshing while the Mac is asleep
Started handling transient feed-refresh failures (DNS, certificate, etc.) by retrying after a few hours instead of treating them as permanent failures
Fixed bug parsing feeds where a title (or other tag) without a prefix appears inside a namespaced section (`<s:variant>`, for instance)
Added more trackers to the block list
Fixed WebKit crash in the detail view caused by re-entrancy
Started saving the response code for 4xx and 5xx responses so the error log shows the right info
Reduced disk writes while syncing article statuses
Fixed a crash that could happen when deleting Feedly folders
Fixed a crash that could happen when building notification thumbnails
Removed images from items in contextual menus in sidebar and timeline
Fixed bug (introduced in 7.0.6) where newly-arrived articles weren’t added to the search index

### 7.1b6 7105 23 June 2026 — branch: main tag: mac-7.1b6

Exclude dinosaurs that have no articles in the database — we might just not have those articles yet
Make Dinosaurs window text field live (don’t require committing editing)

### 7.1b5 7104 22 June 2026 — branch: main tag: mac-7.1b5

Made timeline scrolling faster and smoother
Fixed bug (introduced in 7.0.6) where newly-arrived articles weren’t added to the search index
Fixed a memory leak

### 7.1b4 7103 18 June 2026 — branch: main tag: mac-7.1b4

Removed images from items in contextual menus in sidebar and timeline
Added more detail to the Activity Log: download sizes for image and HTML‑metadata downloads, and a note when a download was served from the cache (instead of over the web)

### 7.1b3 7102 16 June 2026 — branch: main tag: mac-7.1b3

Added more activities and detail to the Activity Log and Current Activity windows
Fixed a memory use issue with marking read/unread/starred/unstarred
Reduced disk writes while syncing article statuses
Fixed a crash that could happen when deleting Feedly folders
Fixed a crash that could happen when building notification thumbnails

### 7.1b2 7101 11 June 2026 — branch: main tag: mac-7.1b2

Fixed Dinosaurs bug where feeds with articles with no dates were ranked using the wrong date — they now use the date the article arrived when there are no other dates
Made the Dinosaurs months field ignore any character that isn’t 0-9
Fixed a performance issue with the Current Activity window
Stopped removing long-running activities from the Activity Log and Current Activity windows — some activities do run for hours. (Unfortunately. iCloud, of course.)
Fixed bug where feed icons didn’t always appear promptly in the sidebar

### 7.1b1 7100 8 June 2026 — branch: main tag: mac-7.1b1

Added Activity Log window — shows what the app has been doing <https://netnewswire.com/help/activity-log.html>
Added Current Activity window — shows what the app is doing right now <https://netnewswire.com/help/current-activity.html>
Added Account Stats window — shows per-account article and status counts and database sizes, plus a Vacuum Databases button <https://netnewswire.com/help/account-stats.html>
Added Dinosaurs window — lists feeds that haven’t updated in n months (with a text field where you specify n) <https://netnewswire.com/help/dinosaurs.html>
Started deleting feeds and folders optimistically from iCloud — sidebar updates immediately instead of waiting for the server
Fixed bug where iCloud feed renames could fail on transient network errors — they’re now retried
Started backing off Feedly status sync to 30 minutes between checks when the last sync had no changes
Stopped feed refreshing while the Mac is asleep
Started handling transient feed-refresh failures (DNS, certificate, etc.) by retrying after a few hours instead of treating them as permanent failures
Fixed bug parsing feeds where a title (or other tag) without a prefix appears inside a namespaced section (`<s:variant>`, for instance)
Added more trackers to the block list
Fixed WebKit crash in the detail view caused by re-entrancy
Started saving the response code for 4xx and 5xx responses so the error log shows the right info

### 7.0.6 7059 26 May 2026 — branch: main tag: mac-7.0.6

Changes since 7.0.5:

Made timeline fetches faster
Fixed bug where the browser setting wasn’t being respected
Fixed bug where shift-upArrow didn’t extend the timeline selection upward
Added AppleScript `selected feeds` property — returns the feeds currently selected in the sidebar (folders and smart feeds not included)
Improved footnote layout in the article view
Lowered memory use by shrinking the Downloader cache
Lowered the minimum time between feed refreshes from 29 minutes to 9 minutes
Started respecting Cache-Control headers (when present) for minimum time between feed refreshes (with a limit of 5 hours as the maximum minimum)

### 7.0.6b2 7057 23 May 2026 — branch: main tag: mac-7.0.6b2

Fixed bug where the browser setting wasn’t being respected
Fixed bug where shift-upArrow didn’t extend the timeline selection upward
Added AppleScript `selected feeds` property — returns the feeds currently selected in the sidebar (folders and smart feeds not included)
Improved footnote layout in the article view
Lowered memory use by shrinking the Downloader cache
Lowered the minimum time between feed refreshes from 29 minutes to 9 minutes
Started respecting Cache-Control headers (when present) for minimum time between feed refreshes (with a limit of 5 hours as the maximum minimum)

### 7.0.6b1 7055 29 Apr 2026 — branch: main tag: mac-7.0.6b1

Made timeline fetches faster by making a schema change (authors are now stored in an authors column instead of in a separate table)

### 7.0.5 7054 28 Apr 2026 — branch: main tag: mac-7.0.5

Changes since 7.0.4:

Started using feed images as specified in the feed. We used to not do this because these weren’t likely to be square, and the app wants square images. It appears these days that those images do tend to be square. Note: due to caching, this change will happen gradually, over several days and weeks
Added paths to default browser popup in settings, for when there are duplicate names, so you can tell which instance of Firefox (or whatever) is which
Added Biblioteca, Tiqoe Dark, and Verdana Revival themes
Fixed a bug where FreshRSS feed settings could get messed up. (This should heal itself, though not necessarily instantly)
Made timeline fetches faster and use less memory for articles
Made various other string manipulation functions faster that are used in generating timeline cells (scrolling performance enhancement)
Added additional database cleanup code at startup — now gets rid of unused author data
Fixed bug generating feed image thumbnail when image is indexed-color 4-bit palette .ico (Club iGen icon, for instance)
Made images in the timeline always use aspect-fit
Added incremental searching to the Error Log window
Replaced C-based Markdown renderer/parser with safer Swift-based parser/renderer
Replaced C-based date parser with safer Swift-based parser (which is also an order of magnitude faster)
Started handling dates like 2020/1/10 in the date parser (even though those dates are invalid, they appear in the wild)
Started handling non-valid two-digit years in pubDate — they would be parsed as (for instance) the year 26 instead of 2026, and now they’re parsed as 2026
Replaced C and Objective-C XML and HTML parsers (RSS, Atom, OPML, page metadata, page links) with safer Swift-based parsers (which are also faster)
Removed dependency on libxml2
Replaced C code to strip HTML with safer Swift code (which is faster)
Replaced Objective-C code to decode entities with faster Swift code

Changes since 7.0.5b3:

Added additional domains to no-minimum-interval list.

### 7.0.5b3 7053 27 Apr 2026 — branch: main tag: mac-7.0.5b3

Added paths to default browser popup in settings, for when there are duplicate names, so you can tell which instance of Firefox (or whatever) is which
Fixed a bug where FreshRSS feed settings could get messed up. (This should heal itself, though not necessarily instantly)
Made timeline fetches faster and use less memory for articles
Added additional database cleanup code at startup — now gets rid of unused author data
Made the date parser a little faster (which makes the feed parsers a little faster)

### 7.0.5b2 7051 23 Apr 2026 — branch: main tag: mac-7.0.5b2

Started using feed images as specified in the feed. We used to not do this because these weren’t likely to be square, and the app wants square images. It appears these days that those images do tend to be square. Note: due to caching, this change will happen gradually, over several days and weeks
Fixed bug generating feed image thumbnail when image is indexed-color 4-bit palette .ico (Club iGen icon, for instance)
Made images in the timeline always use aspect-fit
Improved table rendering in Biblioteca theme
Added some images caches to empty on going to background
Started removing some webviews on going to background
Added incremental searching to the Error Log window
Replaced unsafe C-based Markdown renderer/parser with safer Swift-based parser/renderer
Replaced unsafe C-based date parser with safer Swift-based parser (which is also an order of magnitude faster)
Started handling dates like 2020/1/10 in the date parser (even though those dates are invalid, they appear in the wild)
Replaced unsafe C and Objective-C XML and HTML parsers (RSS, Atom, OPML, page metadata, page links) with safer Swift-based parsers (which are also faster)
Removed dependency on libxml2
Replaced unsafe C code to strip HTML with safer Swift code (which is faster)
Replaced Objective-C code to decode entities with faster Swift code
Made various other string manipulation functions faster that are used in generating timeline cells (scrolling performance enhancement)

### 7.0.5b1 7050 12 Apr 2026 — branch: main tag: mac-7.0.5b1

Fixed bug where the app didn’t correctly detect the system default browser — it would show Safari even when a different browser was set as default. This was apparently a system bug that has since been fixed, but we’ve added a code change that we think would deal with this in case the system breaks in the same way again
Added work-around for feeds with non-valid two-digit years in pubDate — they would be parsed as (for instance) the year 26 instead of 2026, and now they’re parsed as 2026
Added Biblioteca, Tiqoe Dark, and Verdana Revival themes

### 7.0.4 7048 03 Apr 2026 — branch: main tag: mac-7.0.4

Same as 7.0.4b7 except for the version.

Changes since 7.0.3:

Added iCloud setting — turn on/off syncing content of unread articles (the setting itself syncs)
Added iCloud sync feature — Window > iCloud Storage Stats. Allows you to view stats and clean up storage. More details here: <https://netnewswire.com/help/optimize-icloud.html>
Made iCloud start doing weekly cleanups in the background, which will help with syncing performance and with lowering iCloud storage use
Made iCloud better at incremental syncing, so it doesn’t have to start over if it gets interrupted
Added special case for YouTube — don’t put a feed in timeout after a 4xx response. Keep trying. (YouTube feeds have been returning intermittent 4xx responses lately)
Made a change to how images are handled that cuts down on memory and disk use
Improved error messages and error location reporting in the Error Log
Fixed a cause of runaway JavaScript
Made the in-progress mode of the reader view more obvious by using a spinning progress indicator in place of its toolbar icon (when it’s in progress)

### 7.0.4b7 7047 02 Apr 2026 — branch: main tag: mac-7.0.4b7

Make the in-progress mode of the reader view more obvious by using a spinning progress indicator in place of its toolbar icon (while in progress)

### 7.0.4b6 7046 01 Apr 2026 — branch: main tag: mac-7.0.4b6

Improved error messages and error location reporting in the Error Log
Fixed a cause of runaway JavaScript (that caused at least one user to have to force-quite repeatedly)

### 7.0.4b5 7041 29 Mar 2026 — branch: main tag: mac-7.0.4b5

Made a change to how images are handled that will cut down on memory and disk use

### 7.0.4b4 7041 29 Mar 2026 — branch: main tag: mac-7.0.4b4

Sync the setting for syncing unread content in iCloud
Do incremental syncing with iCloud, so it doesn’t have to start over if it gets interrupted
Add special case for YouTube — don’t put a feed in timeout after a 4xx response. Keep trying. (YouTube feeds have been giving intermittent 4xx responses lately)

### 7.0.4b3 7040 26 Mar 2026 — branch: main tag: mac-7.0.4b3

Simplified iCloud Storage Stats — focusing on cleaning up article content records that can be removed

### 7.0.4b2 7039 24 Mar 2026 — branch: main tag: mac-7.0.4b2

New iCloud sync feature — Window > iCloud Storage Stats. Allows you to view stats and clean up storage. More details here: <https://netnewswire.com/help/optimize-icloud.html>
iCloud account now does weekly cleanups in the background, which will help with syncing performance and with lowering iCloud storage use

### 7.0.4b1 7038 19 Mar 2026 — branch: main tag: mac-7.0.4b1

Added a new setting for the iCloud account — you can turn on/off syncing the content of unread articles. If you already have an iCloud account, the setting is on, because that’s how it’s been working this whole time. But for future iCloud accounts the settings defaults to off, since it saves so much time and energy. Note: for this setting to really turn off syncing content of unread articles, it needs to be turned off on all your devices running NetNewsWire. Also note: turning this off won’t magically erase the content that’s already been uploaded — that content will still have to sync. It will get cleaned up gradually, in the normal course of things.

### 7.0.3 7037 18 Mar 2026 — branch: main tag: mac-7.0.3

Same as 7.0.3b1.

### 7.0.3b1 7036 18 Mar 2026 — branch: main tag: mac-7.0.3b1

Fixed bug storing credentials in Keychain when there's a previous item — which could cause authentication issues with syncing systems

### 7.0.2 7035 17 Mar 2026 — branch: main tag: mac-7.0.2

Same as 7.0.2b6.

Changes since 7.0.1:

Added a new Error Log window — see Window > Error Log. It shows errors from refreshing, syncing, keychain, etc. (Note: it probably doesn’t show all possible errors yet. We’re still auditing the code for places to add error logging.)
Further improved the error message reporting for credentials errors
Fixed the missing-endpoint-URL bug with self-hosted sync accounts (FreshRSS most commonly)
Fixed a NewsBlur syncing bug that had the app re-sending previously-sent sync statuses to the server, which was wildly inefficent
Added Cache-Control feature: the app is now looking at the max-age and not downloading the feed again before it’s time — but with an important caveat: any max-age beyond five hours is set to five hours. (Our testing shows that lots of sites that use Cache-Control have it misconfigured for their feeds. The largest max-age we’ve seen is one year, and months are not uncommon.)
Added a 29-minute minimum on refresh for any given feed
Reverted a change where clicking on URLs with #fragment — when they otherwise match the current page URL — would assume an in-page navigation instead of opening in browser. Unfortunately the fragment section is very often not included in the article in the RSS, so we do need to open in browser
Fixed a crash that could happen setting the window title
Now more aggressively unloading memory on moving to the background
Cut down on amount of disk writes — now storing account and feed settings in SQLite databases instead of in plist files, which is more efficient

### 7.0.2b6 7034 17 Mar 2026 — branch: main tag: mac-7.0.2b6

Fixed a NewsBlur syncing bug that had the app re-sending previously-sent sync statuses to the server, which was wildly inefficent
Added Cache-Control feature: the app is now looking at the max-age and not downloading the feed again before it’s time — but with an important caveat: any max-age beyond five hours is set to five hours. (Our testing shows that lots of sites that use Cache-Control have it misconfigured for their feeds. The largest max-age we’ve seen is one year, and months are not uncommon.)
Added a 29-minute minimum on refresh for any given feed
Fixed a bug restoring the window frame for the Error log
Moved saving feed settings/metadata to a background thread (super-small performance optimization)

### 7.0.2b5 7026 14 Mar 2026 — branch: main tag: mac-7.0.2b5

Fixed the missing-endpoint-URL bug with self-hosted sync accounts (FreshRSS most commonly)
Reverted a change where clicking on URLs with #fragment — when they otherwise match the current page URL — would assume an in-page navigation instead of opening in browser. Unfortunately the fragment section is very often not included in the article in the RSS, so we do need to open in browser
Fixed a crash that could happen setting the window title

### 7.0.2b4 7025 13 Mar 2026 — branch: main tag: mac-7.0.2b4

Fixed a concurrency-related crashing bug in the Error Log window

### 7.0.2b3 7024 13 Mar 2026 — branch: main tag: mac-7.0.2b3

Further improved the error message reporting for credentials errors, to help us get closer to fixing the credentials bugs some people are seeing
Added a new Error Log window — see Window > Error Log. It shows errors from refreshing, syncing, keychain, etc. (Note: it probably doesn’t show all possible errors yet. We’re still auditing the code for places to add error logging.)

### 7.0.2b2 7023 8 Mar 2026 — branch: main tag: mac-7.0.2b2

Moved account settings to UserDefaults storage to make it more reliable
Created specific for errors for CredentialError, so we can know better what happened when an error occurs

### 7.0.2b1 7022 8 Mar 2026 — branch: main tag: mac-7.0.2b1

Fixed (we think) some bugs that showed up as the app forgetting credentials for syncing systems (this may have been mainly, or even entirely, on iOS, though)
Now more aggressively unloading memory on moving to the background
Cut down on amount of disk writes — now storing account and feed settings in SQLite databases instead of in plist files, which is more efficient

### 7.0.1 7021 4 Mar 2026 — branch: main tag: mac-7.0.1

Same as 7.0.1b5.

Changes since 7.0:

Runs on macOS 15
Fixed a performance bug with NewsBlur syncing
Fixed bug where the Sparkle appcast URL could be something other than the two supported URLs (release and test build URLs) — made Sparkle updating more reliable
Fixed a crash that could happen when syncing some Reader API syncing systems
Fixed a crash that could happen when removing an account
Fixed a bug aligning unread counts in the sidebar
Fixed a bug where images in the article view could get vertically stretched in some conditions
Fixed a bug where a clicking an anchor link in the article view that should navigate to another spot in the article would open in the browser instead
Fixed bug where multiple About windows could be shown
Fixed a layout bug in the About window where text could get clipped on some machines
Made the version selectable in the About window
Fixed a typo in the About window credits


### 7.0.1b5 7020 3 Mar 2026 — branch: main tag: mac-7.0.1b5

Restore, on macOS 15, the separator between the toolbar and the article view
Restore, on macOS 15, the traditional style unread count pills in the sidebar
Fix, on macOS 15, an alignment bug in the settings window, at the top of the General pane

### 7.0.1b4 7019 26 Feb 2026 — branch: main tag: mac-7.0.1b4

Runs on macOS 15

### 7.0.1b3 7018 26 Feb 2026 — branch: main tag: mac-7.0.1b3

Fixed bug where multiple About windows could be shown
Fixed bug where the Sparkle appcast URL could be something other than the two supported URLs (release and test build URLs)

### 7.0.1b2 7017 17 Feb 2026 — branch: main tag: mac-7.0.1b2

Fixed a crash that could happen when syncing some Reader API syncing systems
Fixed a crash that could happen when removing an account
Made the version selectable in the About window

### 7.0.1b1 7016 17 Feb 2026 — branch: main tag: mac-7.0.1b1

Fixed a performance bug with syncing, with sending read status to NewsBlur
Fixed a bug aligning unread counts in the sidebar
Fixed a typo in the credits
Fixed a layout bug in the About window where text could get clipped on some machines
Fixed a bug where images in the article view could get vertically stretched in some conditions
Fixed a bug where a clicking an anchor link that should navigate to another spot in the article would open in the browser instead

### 7.0 build 7015 26 Jan 2026 — branch: main tag: mac-7.0

Same as 7.0b6.

User-facing changes since 6.2.1:

Adopted Liquid Glass UI
Improved window state restoration when sidebar is collapsed
Added custom About window
Changed link in the Help menu from Slack to Discourse

### 7.0b6 build 7013 24 Jan 2026 — branch: main tag: mac-7.0b6

Made the article view content blur when underneath the toolbar. (Technical detail for the curious: WKWebView has a new property `obscuredContentInsets` for this scenario.)

### 7.0b5 build 7011 22 Jan 2026 — branch: main tag: mac-7.0b5

Decreased the minimum size of the sidebar
Fixed two causes of a bug where small images would sometimes display as much larger than they should be

### 7.0b4 build 7004 14 Jan 2026 — branch: main tag: mac-7.0b4

Fixed Feedly syncing — it’s working again

### 7.0b3 build 7003 10 Jan 2026: - branch: main tag: mac-7.0b3

Fixed bug with persisting the theme selection
Fixed crash adding a Feedly account
Fixed (we think) a crash that could happen during iCloud syncing

### 7.0b2 build 7001 08 Jan 2026: - branch: main tag: mac-7.0b2

Fixed crash when downloading a theme
Fixed hiding read articles (the toggle wasn’t toggling, now it is)

### 7.0b1 build 7000 08 Jan 2026: - branch: main tag: mac-7.0b1

Adopted Liquid Glass UI
Adopted Swift 6.2 structured concurrency
Converted a bunch of code from callback-based to async/await
Improved window state restoration when sidebar is collapsed
Added custom About window
Simplified and made more flexible the progress reporting system
Changed link in the Help from Slack to Discourse
Renamed a bunch of types in the code (Feed -> SidebarItem, WebFeed -> Feed, etc.)
Started moving some code, especially syncing code, into new modules

### 6.2.1 build 6202 03 Dec 2025 - branch: release/mac-6.2.1 tag: mac-6.2.1

Bumped version

### 6.2.1b1 build 6201 29 Nov 2025 - branch release/6.2.1 tag: mac-6.2.1b1

Fixed some crashing bugs
Fixed a bug where, on some Macs, the user couldn’t select an OPML file to import

### 6.2. build 6201 29 Nov 2025 - branch: release/6.2.1 tag: mac-6.2.1b1

Fixed some crashing bugs
Fixed a bug where, on some Macs, the user couldn’t select an OPML file to import

### 6.2 build 6200 1 Nov 2025 - branch: main tag: mac-6.2

Bump version and do release build

### 6.2b4 build 6145 29 Oct 2025 - branch: main tag: mac-6.2b4

Changed Markdown behavior — it now prefers source:markdown, when present, over description and content:encoded, and renders the Markdown as HTML and uses it as the article body
Added a dotted underline to links in the Sepia theme, to make links more visible

### 6.2b3 build 6144 29 Oct 2025 - branch: main tag: mac-6.2b3

Added support for source:markdown to the RSS parser. Markdown is stored in the database. When an article doesn’t already have HTML content, the Markdown will be rendered as HTML. (Note: anyone reading this in October 2025 almost surely does not have any source:markdown elements in their feeds, so this won’t affect you. Here’s more info, for the curious <http://scripting.com/2022/07/19/152235.html?title=devNotesForMarkdownInFeeds>)

### 6.2b2 build 6143 21 Oct 2025 - branch: main tag: mac-6.2b2

Made scrolling of the timeline view faster

### 6.2b1 build 6142 19 Oct 2025 - branch: main tag: mac-6.2b1

Improved http/https caching, reducing bandwidth and battery use
Fixed bug where a feed could be read twice on being added
Fixed bug where the initial download for a new feed didn’t store conditional GET info
Added some special cases where we can and should avoid doing some specific work (such as downloading the home page to find a feed icon)
Worked around a server bug where a server would always respond with a 304 when any conditional GET info is sent (the app drops conditional GET info every 8 days)
Fixed a possible cause of feeds not updating by caching (non-429) 4xx responses for some hours rather than for the duration of the app run
Fixed Atom parser bug with relative URLs
Fixed Atom parser bug where author at root level wasn’t applied to articles
Fixed a bug where the webview can sometimes take a surprisingly long time to appear after launch
Fixed a bunch of AppleScript bugs
Did a few micro performance optimizations
Fixed bug where contextual menu in timeline could be slow to appear
Fixed a possible cause of app icon unread count badge to be out of date
Fixed bug where timeline text could be truncated early when showing max number of lines in timeline and small text
Added ability to copy multiple article URLs
Made Sidebar the first item in toolbar by default
Added Open Application Support Folder (data folder) to Help menu (moved from Debug menu)
Made it so we don’t get one-time codes in random text views
Fixed a bug where images that are links could get underlined in the default theme
Fixed a bug finding a feed in a page that has no body tag
Now using a number formatter for unread counts in the sidebar


### 6.1.11b1 build 6141 9 Sep 2025 - branch: main tag: mac-6.1.11b1

Fixed bug with some favicons rendering weird, with dark vertical lines. Note: due to caching, the fix may take a few days to take effect. <https://github.com/Ranchero-Software/NetNewsWire/issues/4523>

### 6.1.10 build 6140 8 Sep 2025 - branch: main tag: mac-6.1.10

Bump version, do release build

### 6.1.10b4 build 6139 16 Aug 2025 - branch: main tag: mac-6.1.10b4

Adopt secure state restoration; fix bug with state restoration not working in previous betas.

### 6.1.10b3 build 6138 11 Aug 2025 - branch: main tag: mac-6.1.10b3

Fixed bug, introduced in previous test build, that prevented choosing an OPML file to import

### 6.1.10b2 build 6137 13 May 2025 - branch: main tag: mac-6.1.10b2

Fixed bug, introduced in previous test build, that prevented adding a Feedly account

### 6.1.10b1 build 6136 7 May 2025 - branch: main tag: mac-6.1.10b1

Added caching to the downloader (the one that downloads feed icons, favicons, etc.) — make fewer network requests
Worked around The Verge’s bug with character encoding
Fixed bug where links in footnotes — in light mode, using the default theme — would be invisible
Fixed double-underlines on 404 Media links. (Fixed bug where using <u> tag inside an <a> would cause two underlines.)
Added &smallcircle; to the entities decoder
Synced the Mac default theme with the iOS version

### 6.1.9b1 build 6134 11 Jan 2024 - branch: 6.1.9-mac tag: mac-6.1.9b1

Fix some glitches in the default article theme
Fix an issue with slow updates for some feeds (by not paying attention to http Cache-Control response headers [except for openrss.org])

### 6.1.8 build 6133 19 Dec 2024 - branch 6.1.8-mac tag: mac-6.1.8

Fix state restoration bug by building on Xcode 14

### 6.1.8b1 build 6132 18 Dec 2024 - branch 6.1.8-mac tag: mac-6.1.8b1

Hopefully fix state restoration bug by building on Xcode 14

### 6.1.7 build 6131 16 Dec 2024 - branch: mac-6.1.7 tag: mac-6.1.7-release

Fix bug clearing refresh progress
Fix bandwidth bugs with downloading web pages to find feed icons and favicons
Update default theme with enhancements by John Gruber
Space out requests made to openrss.org
Send user-agent with platform, version, and build to openrss.org (and only to that site)

### 6.1.7b1 build 6130 15 Dec 2024 - branch: mac-6.1.7 tag: mac-6.1.7b1

Fix bug clearing refresh progress
Fix bandwidth bugs with downloading web pages to find feed icons and favicons
Update default theme with enhancements by John Gruber
Space out requests made to openrss.org
Send user-agent with platform, version, and build to openrss.org (and only to that site)

### 6.1.6 build 6127 4 Dec 2024 - branch: 6.1.6 tag: mac-6.1.6

Fix bug clearing sync progress for Feedly accounts

### 6.1.5 build 6126 3 Dec 2024 - branch: 6.1.5 tag: mac-6.1.5

Restore toggle sidebar button to toolbar
Add keyboard shortcut for Copy Article URL and Copy External URL menu items
Fix some Applescript support bugs
Add support for 429 responses and Cache-Control header — will use less bandwidth and will be kinder to servers (for On My Mac and iCloud accounts)
Fix a bug with conditional GET support
Support MarsEdit 5 - it will now appear in Share menu
Fix a crashing bug that could happen when adding an account

### 6.1.5b4 build 6125 2 Dec 2024

Make Cache-Control responses persist between runs
Add MarsEdit 5 to Apple events entitlements

### 6.1.5b3 build 6124 30 Nov 2024

Fix bug introduced in previous beta regarding conditional GET info — all back to normal now
Write our own support for Cache-Control response header. Skip downloading a feed when Cache-Control says it’s too soon

### 6.1.5b2 build 6123 29 Nov 2024

Restore toggle sidebar button to toolbar
Add keyboard shortcut for Copy Article URL and Copy External URL menu items
Fix some Applescript bugs
Support MarsEdit 5 - it will now appear in Share menu
Fix a crashing bug that could happen when adding an account
Remove FeedWrangler support code
Fix data race with article status (read/unread and starred/unstarred)
Switch to using built-in URLSession caching — supports Cache-Control response header and other good things — means the app uses less bandwidth and is kinder to the servers it contacts
Add support for handling 429 responses

### 6.1.5b1 build 6121 1 Dec 2023

Add new setting — turn on/off JavaScript for the article pane. It’s on by default, which matches previous behavior. Note that some content — videos and embedded social media posts, for instance — will often require JavaScript to be _on_ in order to work properly. However, for those who want or need greater security and privacy, we’ve made this setting available.

Fix a case where images might not load in the article pane.

### 6.1.4 build 6120 27 June 2023

Same as 6.1.4b1 but as final release.

### 6.1.4b1 build 6119 25 June 2023

Remove Reddit API integration. Remove UI and code for Extensions.

### 6.1.3 build 6118 25 June 2023

Change release notes URL to point to release notes page: https://github.com/Ranchero-Software/NetNewsWire/releases/

### 6.1.3b1 build 6117 18 June 2023

Show Reddit deprecation notice on startup if needed.

### 6.1.2 build 6114 8 Apr 2023

Update default feeds to remove feeds that don’t appear to be active anymore (sadly!).

### 6.1.1 build 6112 13 Mar 2023

Revised Twitter removal warning to not mention any specific month. We’re holding this release until Twitter shuts down free access to its API.

### 6.1.1 build 6111 9 Feb 2023

Same as 6.1.1b4 but with updated build and version number.

### 6.1.1b4 build 6110 9 Feb 2023

Update the Twitter removal warning to say “later in February” instead of “February 9,” since Twitter postponed the removal date to the 13th and might postpone it further.

### 6.1.1b3 build 6109 6 Feb 2023

Update Safari extension icon (credit to Louie Mantia for the new icon)

### 6.1.1b2 build 6108 5 Feb 2023

Remove Twitter integration. On first launch, for people with Twitter feeds, display an alert explaining what happened

Fix a crashing bug that could happen in the sidebar

### 6.1.1b1 build 6107 3 Nov 2022

Fixed a bug that could prevent users from accessing BazQux if an article was missing a field
Fixed an issue that could prevent Feedly users from syncing if they tried to mark too many articles as read at the same time

### 6.1 build 6106 6 April 2022

Small cosmetic change — better alignment for items in General Preferences pane

### 6.1b5 build 6104 3 April 2022

Updated built-in feeds
Building on a new Apple Silicon Mac — testing to make sure all’s well

### 6.1b4 build 6103 27 Feb 2022

Fixed a few font and sizing issues


### 6.1b3 build 6102 - 8 Feb 2022

Two new themes: Hyperlegible and NewsFax
Change in how built-in themes work: they’re part of the app bundle and they’re not copied into the Themes folder. When a built-in theme changes in a new app release, anyone using that new version gets the changes to the built-in theme

### 6.1b2 build 6101 - 17 Jan 2022

Dealt with provisioning profiles, certificates, and IDs. Made notarization service happy.

### 6.1b1 build 6100 - 9 Jan 2022

Article themes. Several themes ship with the app, and you can create your own. You can change the theme in Preferences or by adding the theme switcher to the toolbar.
Copy URLs using repaired, rather than raw, feed links.
Restore article scroll position on relaunching app.
Added Copy Article URL and Copy External URL commands to the Edit menu.
Fixed a bug where using cmd-Q wouldn’t always quit the app as quickly as one might prefer.
Disallow creation of iCloud account in the app if iCloud and iCloud Drive aren’t both enabled.
Fixed bug showing quote tweets that only included an image.
Added a hidden pref to suppress downloading/syncing on start: `defaults write com.ranchero.NetNewsWire-Evergreen DevroeSuppressSyncOnLaunch -bool true`
Video autoplay is now disallowed.
Article view now supports RTL layout.

### 6.0.3b1 build 6033 - 20 May 2021

Feedly: handle API change with deleting and don’t show a spurious error
NewsBlur: don’t fetch articles marked hidden by NewsBlur
FreshRSS: add API endpoint URL example in setup form
iCloud: fixed bug not retaining feeds in a folder where the folder hasn’t been synced yet
Feeds list: smart feeds remain visible despite Hide Read Feeds setting
Keyboard shortcuts: fixed regression where L key wouldn’t go to next unread when feed is all read
Twitter extension: fixed weird bug where an extra https:/ could appear in tweet text

### 6.0.2 build 6032 - 20 April 2021

Same as 6.0.2b1

### 6.0.2b1 build 6031 - 15 April 2021

Inoreader sync: fixed (hopefully) cause of rate limit errors — now doing background sync of statuses much less often - note that this fix needs to be rolled out across all NetNewsWire users in order for it to have full effect
Fixed regression with the L key — now works properly again

### 6.0.1 build 6030 - 1 Apr 2021

Adjusted layout of the add account sheet so that it fits on smaller monitors
Sidebar: properly scale the smart feed icons when sidebar is set to large size in System Preferences

### 6.0.1b2 build 6029 - 29 Mar 2021

Twitter: fixed a date parsing bug that could affect people in some locales, which would prevent Twitter feeds from working for them
Feeds list: fixed bug where newly added feed would be called Untitled past the time when the app actually knows its name
Fixed bug where next-unread command wouldn’t wrap around when you got to the bottom of the Feeds list

### 6.0.1b1 build 6028 - 28 Mar 2021

Timeline: fix bug updating article display when an article with the same article ID appears more than once (which can happen when a person has multiple accounts)
iCloud: won’t add feeds that aren’t parseable, which fixes an error upon trying to rename one of these feeds
Feedbin: fixed a bug with read/unread status syncing

### 6.0 build 6027 - 26 Mar 2021

No code changes since 6.0b5
Changed the feed URL for test builds back to the normal test build feed URL

### 6.0b5 build 6026 - 25 Mar 2021

Fixed a bug where sometimes the app wouldn’t automatically refresh after the Mac wakes from sleep
Updated the Help book link to the 6.0 Mac help book website
App now displays a helpful error message if you don’t have iCloud Drive enabled and were able to successfully add an iCloud Account

### 6.0b4 build 6024 - 23 Mar 2021

Feedly: Deleting a feed successfully no longer shows an alert and leaves the feed in the sidebar
iCloud sync: fixed a bug where, in some circumstances, dragging a feed from elsewhere in the sidebar to the iCloud account could trigger the feed-finder
NetNewsWire will now refresh on launch if you have the Debug menu enabled
Article view: footnotes should now work with articles from a Feedly account

### 6.0b3 build 6023 - 16 Mar 2021

Article view: fixed bug where URL status field might not disappear when switching articles
iCloud sync: dragging feeds from elsewhere in the sidebar to the iCloud account won’t trigger the feed-finding process since this is a better experience for migrating
Syncing: fixed a bug authenticating with some sync services when the user has some special characters in their password
Preferences: removed checkbox for showing unread count in the Dock — control this instead via System Preferences > Notifications > NetNewsWire > Badge app icon


### 6.0b2 build 6022 - 13 Mar 2021

Feeds list: when dragging feeds/folders from one account to another, the operation is now *always* copy, to avoid data loss due to misunderstanding that moving a feed between accounts does not move its read/starred statuses
iCloud sync: refined logic to improve performance of large uploads
Fixed a crashing bug that could happen when deleting an iCloud-synced folder
Fixed a crashing bug, triggered by bad server data, that could happen when validating credentials with syncing systems that use the Reader API

### 6.0b1 build 6012 - 7 Mar 2021

Article view: fixed several layout edge cases, including with fullscreen
Timeline: fixed a bug scrolling up via arrow key where a row might not be fully visible when it should be

### 6.0a6 build 6011 - 6 Mar 2021

Article view: make code and preformatted fonts and sizes follow Apple’s precedents more closely
Article view: removed a stray line next to the timeline/article separator
Debug menu: add Force Crash command (beware: works in production)
Debug menu: allow Test Crash Log Sender to work in production

### 6.0a5 build 6010 - 3 Mar 2021

Performance boost: use compression with content synced in CloudKit
Fixed bug where detail view title bar could be overlapped by toolbar when in full screen
Fixed bug where add-feed window could block when syncing CloudKit statuses
Added hidden pref to mark all as read in a feed when double-clicking on it in the sidebar and opening its home page (defaults write com.ranchero.NetNewsWire-Evergreen GruberFeedDoubleClickMarkAsRead -bool true)
Switched the crash log catcher URL to our brand-new crash log catcher server

### 6.0a4 build 6009 - 22 Feb 2021

Fix a bug with keyboard shortcuts on Big Sur (for real this time)
Change drag-and-drop behavior to default to copy when dragging between accounts
Show a single error message when dragging feeds into an account and some of the feeds can’t be found

### 6.0a3 build 6008 - 21 Feb 2021

Use the new URL for the crash report catcher (so that we actually get crash logs again)
Update other URLs to point to netnewswire.com when correct
Fix a bug with keyboard shortcuts on Big Sur
Show folders more quickly in the iCloud account when dragging a folder into that account

### 6.0a2 build 6007 - 6 Feb 2021

Fix regression in Preferences toolbar (placement of icons was wrong on Big Sur)
Fix regression in Twitter support (it wasn’t working)

### 6.0a1 build 6006 - 4 Feb 2021

Feeds list: added contextual menu items for always showing reader view and for notifications
Feeds list: now respects the size chosen in System Preferences > General > Sidebar icon size
iCloud syncing: don’t inadvertently clear progress indicator when copying a folder and an error was encountered
Notifications: don’t open app when closing a notification

### 6.0d5 build 6005 - 22 Jan 2021

Added some shadow to the app icon
Fixed bug where iCloud account description was truncated in Catalina, in account setup
Fixed bug with iCloud account where undoing deletes of read feeds left articles deleted
Fixed bug connecting to Inoreader when username has a + character
Fixed bug with NewsBlur when all feeds are in folders
Fixed long beachball on quit that could happen with the iCloud account (due to a long sync)

### 6.0d4 build 6004 - 16 Jan 2021

* Big Sur app icon
* Big Sur UI (when running on Big Sur)
* App is now sandboxed
* Syncing via iCloud
* Syncing via BazQux, Inoreader, NewsBlur, The Old Reader, and FreshRSS
* Special support for Twitter and Reddit feeds
* Share extension, so you can send URLs to NetNewsWire
* Preference to change article text size
* Preference to set preferred browser
* External link, when available, shows in article view
* High resolution icons in the sidebar (when available)

## 5.1.3 build 3018 - 9 Nov 2020

* Fixed a crashing bug that could happen with empty titles in the timeline
* Fixed a crashing bug that could happen when adding a feed

### 5.1.3b1 build 3017 - 6 Nov 2020

* Fixed a crashing bug that could happen with empty titles in the timeline
* Fixed a crashing bug that could happen when adding a feed

## 5.1.2 build 3016 - 31 Oct 2020

* Fixed a crashing bug in the timeline
* Fixed a background color bug in dark mode in the timeline
* Fixed a crashing bug updating the browser popup in Preferences
* Feedbin: fixed bug where credentials couldn’t be updated
* Feedly: fixed bug syncing feed name changes
* Feedly: fixed a bug adding a feed to a Feedly collection that has a + in its name
* On My Mac: increased performance downloading feeds in the On My Mac account

### 5.1.2b3 build 3015 - 29 Oct 2020

* Fixed bug where Feedbin credentials couldn’t be updated

### 5.1.2b2 build 3014 - 26 Oct 2020

* Fixed a crashing bug in the timeline
* Fixed a background color bug in dark mode in the timeline
* Fixed a crashing bug updating the browser popup in Preferences
* Feedly: fixed bug syncing feed name changes

### 5.1.2b1 build 3013 - 17 Oct 2020

* Increased performance downloading feeds in the On My Mac account
* Fixed a bug adding a feed to a Feedly collection that has a + in its name

## 5.1.1 build 3012 - 5 Oct 2020

* Preferences: restored ability to set default RSS reader
* Fixed bug where o key wouldn’t mark older as read
* Fixed a crash in the code that handles URLs with non-ASCII characters
* Fixed an Open System Preferences button in an alert that didn’t work
* Fixed a crash handling a specific type of really weird URL
* Fixed a possible hang when adding a feed to Feedly (and the feed isn’t found)
* Fixed some UI issues to do with adding a Feedly account
* Fixed contrast in footnotes indicator
* Fixed bug where duplicate accounts (same username and service) could be made
* Fixed bug where open in Safari in background might not open in the background

### 5.1.1a2 build 3011 - 1 Oct 2020

* Fixed a crash handling a specific type of really weird URL
* Fixed a possible hang when adding a feed to Feedly (and the feed isn’t found)
* Fixed some UI issues to do with adding a Feedly account
* Fixed contrast in footnotes indicator
* Fixed bug where duplicate accounts (same username and service) could be made
* Fixed bug where open in Safari in background might not open in the background

### 5.1.1a1 build 3010 - 22 Sep 2020

* Preferences: restored ability to set default RSS reader
* Fixed bug where o key wouldn’t mark older as read
* Fixed a crash in the code that handles URLs with non-ASCII characters
* Fixed an Open System Preferences button in an alert that didn’t work

### 5.1b2 build 3005 - 8 Sep 2020

* Articles with non-ASCII URLs can now open in browser
* Adding feeds with non-ASCII URLs now works
* Feeds view, timeline: fixed bug where multiple selection could result in showing only unread articles
* Help menu: NetNewsWire Help now links to the 5.1 help book
* Inspector: window title now matches name of thing being inspected
* VoiceOver: fix bug navigating into the Add Account table
* Fixed crash that could happen when adding an account
* Preferences: Removed non-working (due to sandboxing) feature for setting the default RSS reader

### 5.1a2 build 3004 - 1 Sep 2020

* Feeds view: fixed bug where unread counts might be misplaced at startup
* Timeline: fixed extra row of pixels in swipe actions
* Article view: tweaked some colors
* Toolbar: reader view button is now not blurry on non-retina machines
* Toolbar: review view animation looping fixed
* Inspector: fixed some layout/spacing issues
* Preferences: tweaked text relating to holding down the shift key
* Dock unread count: now asks for permission so it can show it

### 5.1d3 build 3003 - 20 Aug 2020

* Feedly syncing
* Reader view
* Notifications (configure per feed in the Info window)
* Sandboxing
* Multiple windows - File > New Window
* View > Hide Read Feeds
* View > Hide Read Articles (also a filter button above timeline for this)
* Clean Up command (to immediately hide read articles when hide-read-articles is on)
* Feeds view: remember expansion state between runs
* Timeline: more compact rows (source and date on same line)
* Timeline: sort menu on top
* Timeline: swipe actions
* Article view: shift-space scrolls backwards
* AppleScript: article now has a feed property
* Hold down shift to temporarily toggle open-in-browser in background preference
* Article > Mark Above as Read, Mark Below as Read
* Choose preferred browser (for viewing web pages)

## 5.0.4 build 2622 - 8 Aug 2020

* Performance enhancement: fetching articles is faster and uses less memory
* Changed the retention policy to match iOS
* Feeds view: fixed bug where multiple sequential deletes could mess up the current selection index
* Article view: dealt with Twitter change that caused Twitter embeds to get cut off
* Article view: properly size emojis that are actually graphics (from Wordpress, for instance)
* Article view: stop playing any audio if the window is closed
* Article view: don’t let line lengths get too long
* Article view: fixed display of BandCamp widgets
* OPML export: use an accessory view instead of an intermediate sheet
* Add Folder: disable Add Folder button when text field is empty
* Feed icons: get more icons from Feedbin; get favicons from some tricky cases
* Add Feed: now allows IPv6 literal URLs
* Feed discovery: give less weight to feeds with the word “podcast” in them, because they’re probably not what we want
* Refreshing: fixed bug where automatic refreshing might not happening after the computer wakes from sleep
* Preferences > Accounts: Renamed “Create” account button to “Add Account”
* Fixed bug where a Feedbin article could stay unread right after you select it
* Fixed bug where folder names with double quotes would have the quotes replaced with the HTML entity for quote
* When importing from NNW 3, the app now ignores script feeds (since we don’t have that feature yet)
* Fixed bug where, right after initial launch, the spacebar might not work to go to next unread article
* Pressing return now opens the selected article in your browser

### 5.0.4b1 build 2621 - 3 Aug 2020

* Changed the retention policy to match iOS
* Performance enhancement: fetching articles is faster and uses less memory

### 5.0.4d2 build 2620 - 9 July 2020

* Feeds view: fixed bug where multiple sequential deletes could mess up the current selection index
* Article view: dealt with Twitter change that caused Twitter embeds to get cut off
* Article view: properly size emojis that are actually graphics (from Wordpress, for instance)
* Article view: stop playing any audio if the window is closed
* Article view: don’t let line lengths get too long
* Article view: fixed display of BandCamp widgets
* OPML export: use an accessory view instead of an intermediate sheet
* Add Folder: disable Add Folder button when text field is empty
* Feed icons: get more icons from Feedbin; get favicons from some tricky cases
* Add Feed: now allows IPv6 literal URLs
* Feed discovery: give less weight to feeds with the word “podcast” in them, because they’re probably not what we want
* Refreshing: fixed bug where automatic refreshing might not happening after the computer wakes from sleep
* Preferences > Accounts: Renamed “Create” account button to “Add Account”
* Fixed bug where a Feedbin article could stay unread right after you select it
* Fixed bug where folder names with double quotes would have the quotes replaced with the HTML entity for quote
* When importing from NNW 3, the app now ignores script feeds (since we don’t have that feature yet)
* Fixed bug where, right after initial launch, the spacebar might not work to go to next unread article
* Pressing return now opens the selected article in your browser

