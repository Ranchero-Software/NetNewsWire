# iOS Release Notes

### 7.5 build 7306 31 Dec 2026 - branch: main tag: iOS-7.5-7306

Added a Validate Feed command to the menus for feeds in the feeds list — it opens the RSS or JSON Feed validator in your browser
Added the article title when sharing to Mastodon apps (Mastodon, Ivory, Ice Cubes, and Mona), Bluesky, and Threads
Added an [[external_link_host]] tag for themes — it’s just the host of the article’s external link
Changed the external link in the Default theme to look like other links
Fixed bug where tapping an article right after returning to the timeline could show the article and then go back to the timeline
Fixed bug where tapping a feed right after returning to the feeds list could show the timeline and then go back to the feeds list
Fixed (we hope, but this isn’t the first time we’ve had this hope for this bug; far from it) a crash in navbar layout

### 7.5 build 7305 29 Dec 2026 - branch: main tag: iOS-7.5-7305

Added new Default article theme. Added new Evergreen article theme, which is the old default. Existing users using Default will automatically switch to Evergreen. New users will get Default
Added separate settings for hiding read articles in each of Today, Starred, feeds, and folders. This replaces the old system, where each feed and folder had its own setting
Added Hide Read Articles In to Settings > Timeline — also available by touching and holding the filter button in the timeline
Added a button for showing read articles when the timeline has no unread articles and read articles are hidden
Added a Selection Color setting to Settings > General — Automatic (the default), Accent Color, Muted Accent Color, or Gray
Added an Unread Indicator setting to Settings > Timeline — Accent Color, Gray, or None
Made the timeline use the first sentence as the title for title-less articles
Made the feed name and date always appear above the title in the timeline, so that setting has been removed
Made several small tweaks to the look of the timeline — background and separator colors, medium weight for the feed name and date, and slightly rounder corners on large thumbnails
Centered the unread indicator vertically with the feed image in the timeline
Replaced the generic icon for feeds with a colored tile showing the feed’s first letter
Made dots, instead of unread counts, the default for people new to the app
Made dark feed images easier to see in dark mode
Added special cases for feed images for a bunch of feeds, including Wired, The Guardian, Six Colors, and xkcd
Fixed bug where the background behind a feed image could be wrong after switching between light and dark mode
Fixed bug where a feed image could be blank due to being fully transparent
Fixed display of articles in NASA feeds which include the entire web page
Fixed bug where icons in links and buttons could appear at full width in the article view
Did special case for display of images in Scripting News — they appear to the right of the text when they’re beside text

### 7.4.1 build 7256 20 Dec 2026 - branch: main tag: iOS-7.4.1-7256

Submitted to App Store 21 Dec. 2026. Originally a TestFlight release.

Changes since 7.4:

Added a setting to Settings > Timeline — Keep Selected Articles When Filtering. It’s on by default. When it’s off, filtering removes the selected article too, and the next article gets selected so you keep your place in the list. (The article you’re reading always stays when the article view covers the timeline, as on iPhone)
Stopped removing articles from the Starred smart feed as soon as they’re unstarred — they stay until you leave the feed or use the Clean Up keyboard command
Made the Clean Up keyboard command remove unstarred articles from the Starred smart feed
Fixed bug where timeline toolbar could be missing
Made marking-read-while-scrolling work more reliably on iPad
Turned off the swipe-back-from-anywhere gesture in the article view when Swipe Between Articles is on, since it conflicted with swiping between articles. (Swiping from the left edge still goes back to the timeline)

Changes since 7.4.1 build 7255:

Added a setting to Settings > Timeline — Keep Selected Articles When Filtering. It’s on by default. When it’s off, filtering removes the selected article too, and the next article gets selected so you keep your place in the list. (The article you’re reading always stays when the article view covers the timeline, as on iPhone)
Stopped removing articles from the Starred smart feed as soon as they’re unstarred — they stay until you leave the feed or use the Clean Up keyboard command
Made the Clean Up keyboard command remove unstarred articles from the Starred smart feed

### 7.4.1 build 7255 19 Dec 2026 - branch: main tag: iOS-7.4.1-7255

Kept the selected article in the timeline and in the article view when hiding read articles, cleaning up, or marking all, above, or below as read, so you don’t lose what you’re reading or lose your place
Kept the selected article in the Starred smart feed when unstarring
Fixed (we hope, again) a crash when the article view hides or shows the navigation bar and toolbar

### 7.4.1 build 7254 18 Dec 2026 - branch: main tag: iOS-7.4.1-7254

Fixed bug where timeline toolbar could be missing
Made marking-read-while-scrolling work more reliably on iPad
Turned off the swipe-back-from-anywhere gesture in the article view when Swipe Between Articles is on, since it conflicted with swiping between articles. (Swiping from the left edge still goes back to the timeline)

### 7.4 build 7252 15 Dec 2026 - branch: main tag: iOS-7.4-7252

Submitted to App Store 16 Dec. 2026. Originally a TestFlight release.

Changes since 7.3.1:

Added Miniflux syncing — sign in with a username and password or an API token. Thanks to Dave Marquard (who also does the awesome NetNewsWire themes site) for this feature!
Added a Mark as Read setting to Settings > General — manually only, when selected (the default), or when selected or scrolled past
Added marking articles read as they scroll past the top of the timeline (when that setting is on) — an article counts as scrolled past once it’s mostly under the navigation bar. Undo restores everything that one stretch of scrolling marked. Articles aren’t marked while a finger is still on the screen, or when they scroll back into view before they would be marked
Added space after the last article when marking read on scroll, so the last articles can scroll past the top too
Made cleaning up the timeline (Mark All as Read with the read filter on, or turning on the read filter) remove the selected article too, if it’s read
Made undo of Mark All as Read restore the previous selection right away
Simplified the Mark All as Read confirmation — dropped the Open Settings button and message
Changed the Mark All as Read toolbar icon to a checkmark in a circle, so it doesn’t look so large and out-of-place with the other toolbar icons
Made unstarred articles leave the Starred smart feed right away (unless the article is selected)
Kept the open article in the Starred smart feed when it’s unstarred on another device or by a sync service
Made tapping the current article in the timeline show it again, instead of doing nothing, after returning to the timeline
Kept the timeline’s selected article in place when the iPad sidebar shows or hides. Thanks to Dave Marquard for this fix!
Stopped syncing article content to iCloud for unread articles — starred articles still sync their content. Removed the setting for it
Stopped requiring iCloud Drive when adding an iCloud account, since syncing no longer needs it
Switched Find in Article to the system find bar — fixes a bug on iPad where the find bar kept the previous article’s text and results, and Next and Previous did nothing
Made the article view use a high-resolution copy of the main image (via srcset) when the feed has one
Improved detection of seemingly-duplicated images, so we get less of images that appear to be shown twice (especially with Feedbin)
Stopped showing the feed’s image in Reader View when the web page has its own images, which avoids one of the major causes of showing the same image twice
Made Reader View available in the toolbar’s overflow menu when there isn’t room for its button
Made the article view inspectable with Safari’s Web Inspector
Stopped scripts in embedded iframes from navigating the article view to another page
Refreshed the footnote popovers, and stopped footnote buttons from shrinking in the default theme
Kept the reader’s place in an article when the split view changes display mode
Made long feed and folder names in the sidebar truncate at the end
Added Reader View requests and failures to the Activity and Error logs
Made Error log entries for feed download and parse errors more concise — they no longer repeat the HTTP status or feed URL, and parse errors now include the feed URL
Added support for some additional invalid-but-parseable date formats
Updated the Tiqoe Dark theme — styles for Ghost, xkcd, Cat and Girl, Atavist, ProPublica, and Daring Fireball, and article text that keeps the same line length at different font sizes
Fixed (we think, we hope) a crash on iPhone on iOS 27 when the article view hides or shows the navigation bar and toolbar
Fixed a crash when a feed’s title is just a combining mark
Fixed a hang when tapping More in a swipe action in the sidebar or timeline, for feeds with many articles
Fixed a flash of white in the article view in dark mode
Fixed bug where the article view’s scroll indicator was dark in dark mode
Fixed bug where Reader View didn’t work for some articles
Fixed bug where some WordPress lazy-loaded images were stretched in the article view
Fixed bug where the same article in two accounts (On My iPhone and iCloud, for instance) could be confused when selecting or restoring the selection
Fixed bug where a sidebar row could overlap another row while the sidebar’s width was changing
Fixed bug in Add Feed where the cursor jumped to the end of the text on the first edit
Fixed bug on iPad where resizing the window could change the saved sidebar setting
Fixed bug on Duo where the Reader View and Share buttons could be drawn in the navigation bar
Fixed the timeline’s scroll indicator placement on Duo when the toolbar is on the right edge
Fixed the spacing to the right of the feed icon in Settings > Dinosaurs

Changes since build 7251:

Fixed bug where the article view toolbar didn’t show

### 7.4 build 7251 15 Dec 2026 - branch: main tag: iOS-7.4-7251

Brought back the extra space after the last article in the timeline when marking read on scroll is on, so the last articles get marked read when scrolled past again, not when shown — the change in the previous beta was not an improvement
Fixed bug where some WordPress lazy-loaded images were stretched in the article view
Fixed (we think, we hope) a crash on iPhone on iOS 27 when the article view hides or shows the navigation bar and toolbar

### 7.4 build 7250 14 Dec 2026 - branch: main tag: iOS-7.4-7250

Made the last articles in the timeline get marked read when they’re shown, rather than scrolled past, when marking read on scroll is on — and removed the extra space after the last article
Stopped showing the feed’s image in Reader View when the web page has its own images, which avoids one of the major causes of showing the same image twice
Made Reader View available in the toolbar’s overflow menu when there isn’t room for its button
Fixed bug where the article view’s scroll indicator was dark in dark mode
Fixed bug in Add Feed where the cursor jumped to the end of the text on the first edit
Fixed bug on iPad where resizing the window could change the saved sidebar setting

### 7.4 build 7248 8 Dec 2026 - branch: main tag: iOS-7.4-7248

Stopped marking articles read on scroll while a finger is still on the screen, and when articles scroll back into view before they would be marked
Kept the timeline’s selected article in place when the iPad sidebar shows or hides. Thanks to Dave Marquard for this fix!
Fixed the spacing to the right of the feed icon in Settings > Dinosaurs

### 7.4 build 7247 7 Dec 2026 - branch: main tag: iOS-7.4-7247

Made cleaning up the timeline (Mark All as Read with the read filter on, or turning on the read filter) remove the selected article too, if it’s read
Made undo of Mark All as Read restore the previous selection right away
Kept the open article in the Starred smart feed when it’s unstarred on another device or by a sync service
Hid the Next button after the last article in the timeline — it’s off for now
Made tapping the current article in the timeline show it again, instead of doing nothing, after returning to the timeline
Stopped scripts in embedded iframes from navigating the article view to another page
Added Reader View requests and failures to the Activity and Error logs
Made Error log entries for feed download and parse errors more concise — they no longer repeat the HTTP status or feed URL, and parse errors now include the feed URL
Fixed bug on Duo where the Reader View and Share buttons could be drawn in the navigation bar
Fixed the timeline’s scroll indicator placement on Duo when the toolbar is on the right edge
Fixed bug where the same article in two accounts (On My iPhone and iCloud, for instance) could be confused when selecting or restoring the selection

### 7.4 build 7246 5 Dec 2026 - branch: main tag: iOS-7.4-7246

Added a Mark as Read setting to Settings > General — manually only, when selected (the default), or when selected or scrolled past
Added marking articles read as they scroll past the top of the timeline (when that setting is on) — an article counts as scrolled past once it’s mostly under the navigation bar. Undo restores everything that one stretch of scrolling marked
Added space after the last article when marking read on scroll, so the last articles can scroll past the top too
Added a Next button after the last article in the timeline — it goes to the next feed or folder with unread articles. Usable via keyboard with down arrow from the last article, then press Return or Space
Changed the Mark All as Read toolbar icon to a checkmark in a circle, so it doesn’t look so large and out-of-place with the other toolbar icons
Made unstarred articles leave the Starred smart feed right away (unless the article is selected)
Stopped syncing article content to iCloud for unread articles — starred articles still sync their content. Removed the setting for it
Stopped requiring iCloud Drive when adding an iCloud account, since syncing no longer needs it
Made the article view use a high-resolution copy of the main image (via srcset) when the feed has one
Improved detection of seemingly-duplicated images, so we get less of images that appear to be shown twice (especially with Feedbin)
Refreshed the footnote popovers, and stopped footnote buttons from shrinking in the default theme
Added support for some additional invalid-but-parseable date formats
Kept the reader’s place in an article when the split view changes display mode
Fixed a flash of white in the article view in dark mode
Fixed a crash when a feed’s title is just a combining mark
Fixed bug where a sidebar row could overlap another row while the sidebar’s width was changing
Made long feed and folder names in the sidebar truncate at the end
Fixed bug where Reader View didn’t work for some articles
Updated the Tiqoe Dark theme — styles for Ghost, xkcd, Cat and Girl, Atavist, ProPublica, and Daring Fireball, and article text that keeps the same line length at different font sizes

### 7.4 build 7245 27 Nov 2026 - branch: main tag: iOS-7.4-7245

Added Miniflux syncing — sign in with a username and password or an API token. Thanks to Dave Marquard (who also does the awesome NetNewsWire themes site) for this feature!
Made the article view inspectable with Safari’s Web Inspector
Switched Find in Article to the system find bar — fixes a bug on iPad where the find bar kept the previous article’s text and results, and Next and Previous did nothing
Fixed a hang when tapping More in a swipe action in the sidebar or timeline, for feeds with many articles
Simplified the Mark All as Read confirmation — dropped the Open Settings button and message

### 7.3.1 build 7244 21 Nov 2026 - branch: main tag: iOS-7.3.1-7244

Changes since 7.3:

Moved the Reader View button into the vertical row of buttons on Duo
Moved the next-unread button to right below the next and previous buttons on Duo, when the buttons are in a vertical row — easier to reach with your thumb
Stopped refreshing Reddit feeds, since Reddit no longer offers RSS feeds
Updated the Tiqoe Dark theme — styles for primary images, enclosures, and captions, and fixes for TechCrunch, Macworld, and the-ebook-reader articles
Fixed a bug where installing a theme from the themes gallery in Settings didn’t show the install prompt

Changes since build 7243:

Fixed a bug where installing a theme from the themes gallery in Settings didn’t show the install prompt

### 7.3.1 build 7243 20 Nov 2026 - branch: main tag: iOS-7.3.1-7243

Fix (hopefully, we think) a crash related to a nil title in the navbar

### 7.3.1 build 7241 19 Nov 2026 - branch: main tag: iOS-7.3.1-7241

Moved the Reader View button into the vertical row of buttons on Duo
Moved the next-unread button to right below the next and previous buttons on Duo, when the buttons are in a vertical row — easier to reach with your thumb
Stopped refreshing Reddit feeds, since Reddit no longer offers RSS feeds
Updated the Tiqoe Dark theme — styles for primary images, enclosures, and captions, and fixes for TechCrunch, Macworld, and the-ebook-reader articles

### 7.3 build 7238 16 Nov 2026 - branch: main tag: iOS-7.3-7238

Changes since 7.2:

Bumped minimum iOS version from 17 to 18

Rebuilt Settings in SwiftUI, with separate Appearance, Sidebar, Timeline, and Articles screens, and an icon for each row
Added Show Today, Show All Unread, and Show Starred settings, to hide smart feeds
Added a Show Feed Icons setting for the sidebar
Added a Grayscale Icons setting — for feed icons and author avatars (article thumbnails stay in color)
Added a Feed Icons setting to Settings > Timeline — Automatic (folders, smart feeds, and authors with avatars), Always, or Never
Added Fade Read Articles, Feed Name and Date Above Title (on by default), and Full Titles, No Preview settings to Settings > Timeline
Added a Show Previews in Context Menus setting
Added a Swipe to Next/Previous Article setting — off for new users, on for existing users
Added a link to the themes gallery in the themes screen
Added version string to the About view
Added a Copy command to the version string in Settings and in the About view — touch and hold to copy

Added article thumbnails to the timeline — choose large or small in Settings > Timeline. Default is none
Changed the background behind feed icons to the system fill color
Made timeline rows always show the author or feed name, instead of leaving that spot empty
Made the timeline separators more visible — they now use the standard iOS separator color
Added an article preview to the timeline context menu — touch and hold an article to see it, and tap the preview to open the article
Made a swiped timeline row update (read, unread, or starred) before it animates back into place
Added an entry to the Errors Log when a tap in the timeline is ignored

Made arrow key navigation work from the timeline to the article view and back, and made the up and down arrow keys scroll the article view
Made a left-edge swipe over an article reveal the timeline
Made iPad better remember sidebar visibility changes you make
Made the sidebar show on first run on Duo
Fixed bug where going back to the timeline from a fullscreen article would forget that you were in fullscreen mode
Kept the reader’s place better in an article across a rotation
Refreshed the Find in Article controls — translucent, with spacing that adjusts for the keyboard
Made the Current Activity sheet opaque — looked muddy in dark mode

Added support for enclosures and Media RSS
Added enclosures to the article view (at the bottom) — you can see images from Mastodon feeds, play an MP3, etc.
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

Fixed extra vertical space in MacRumors articles
Fixed inline footnotes in FreshRSS articles
Fixed embedded YouTube videos (and other iframes) not loading on sites that use Optimole lazy loading
Fixed blog.rust-lang.org articles — JavaScript is turned off for them, and their noscript content is shown

Fixed the layout and resizing of the full-screen image viewer on Duo
Fixed bug with footnote popover positioning on Duo
Removed the empty navigation bar over articles when the bar buttons move to the side on iPhone Duo
Fixed a case where the article view could fail to load because no web view was ready
Worked around an Apple crashing bug in iOS 27.2

Changes since 7.3 (7237):

Fixed bug where separators didn’t appear in the timeline settings screen

### 7.3 build 7237 16 Nov 2026 - branch: main tag: iOS-7.3-7237

Rebuilt Settings in SwiftUI, with separate Appearance, Sidebar, Timeline, and Articles screens, and an icon for each row
Reorganized Settings slightly to make it easier to navigate
Added a link to the themes gallery in the themes screen
Added a Swipe to Next/Previous Article setting — off for new users, on for existing users
Made arrow key navigation work from the timeline to the article view and back, and made the up and down arrow keys scroll the article view
Made iPad better remember sidebar visibility changes user makes
Made the sidebar show on first run on Duo
Fixed bug where going back to the timeline from a fullscreen article would forget that you were in fullscreen mode
Made a swiped timeline row update (read, unread, or starred) before it animates back into place
Made the Current Activity sheet opaque — looked muddy in dark mode
Made the filename of an audio enclosure a link
Fixed duplicate images in brettterpstra.com articles
Skipped Blogger’s tiny thumbnail as an article’s primary image
Allowed thumbnail downloading in Low Data Mode
Made the activity log show every thumbnail download (not just failures), with the feed name and article title
Fixed a case where the article view could fail to load because no web view was ready

### 7.3 build 7236 12 Nov 2026 - branch: main tag: iOS-7.3-7236

Added Gray theme — inspired by newsprint design but not meant to be a literal copy
Added Plum theme — uses the same layout as the Gray theme but with color
Added an optional grayscaleIcon key to theme Info.plist files — when true, the feed icon or author avatar in the article view is grayscale. The Gray theme uses this new feature
Fixed bug where folder icons weren’t grayscale when Grayscale Feed Icons is on
Added an entry to the Errors Log when a tap in the timeline is ignored

### 7.3 build 7233 9 Nov 2026 - branch: main tag: iOS-7.3-7233

Added Show Today, Show All Unread, and Show Starred settings, to hide smart feeds
Added a Show Feed Icons setting for the sidebar
Added a Grayscale Icons setting — for feed icons and author avatars (article thumbnails stay in color)
Added Fade Read Articles, Feed Name and Date Above Title, and Full Titles, No Preview settings to Settings > Timeline Layout
Reorganized Settings > Timeline Layout to better match the Mac version
Added a Show Previews in Context Menus setting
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

### 7.3 build 7231 6 Nov 2026 - branch: main tag: iOS-7.3-7231

Work around Apple crashing bug in iOS 27.2 beta. (Stop using <= and >= with Dates.)

### 7.3 build 7230 6 Nov 2026 - branch: main tag: iOS-7.3-7230

Made separators more visible in the timeline, for real this time

### 7.3 build 7229 6 Nov 2026 - branch: main tag: iOS-7.3-7229

Made small thumbnails fill the space (aspect fill) — images are cropped from the sides and bottom, never the top, so faces and other important parts are more likely to stay in view
Gave large thumbnails rounded corners, to match small thumbnails and feed icons
Removed the background color behind thumbnails, and added a faint placeholder color that shows until a thumbnail loads
Changed the background behind feed icons to the system fill color
Made the timeline separators more visible — they now use the standard iOS separator color

### 7.3 build 7228 5 Nov 2026 - branch: main tag: iOS-7.3-7228

Added support for enclosures and Media RSS
Added enclosures to the article view (at the bottom) — you can see images from Mastodon feeds, play an MP3, etc.
Made YouTube enclosures play in the privacy-enhanced YouTube player (youtube-nocookie.com)
Made the article view show plain text or media:description when an article has no HTML content
Made image downloading kinder to servers — honors Retry-After, waits after errors, and limits downloads to two at a time per host
Added a Feed Icons setting to Settings > Timeline Layout — Automatic (folders, smart feeds, and authors with avatars), Always, or Never
Added article thumbnails to the timeline — choose Settings > Timeline Layout > Thumbnail Size to pick large or small. Default is none
Refreshed the Find in Article controls — translucent, with spacing that adjusts for the keyboard
Kept the reader’s place better in an article across a rotation
Made a left-edge swipe over an article reveal the timeline
Fixed the layout and resizing of the full-screen image viewer on Duo
Fixed bug with footnote popover positioning on Duo
Removed the empty navigation bar over articles when the bar buttons move to the side on iPhone Duo

### 7.3 build 7226 22 Oct 2026 - branch: main tag: iOS-7.3-7226

Added an article preview to the timeline context menu — touch and hold an article to see it, and tap the preview to open the article
Added version string to the About view
Added a Copy command to the version string in Settings and in the About view — touch and hold to copy
Fixed inline footnotes in FreshRSS articles
Fixed extra vertical space in MacRumors articles
Bumped minimum iOS version from 17 to 18

### 7.2 build 7221 11 Oct 2026 - branch: main tag: iOS-7.2-7221

Submitted to App Store 15 Oct. 2026. Originally a TestFlight release.

Changes since 7.1.4:

Added unread count display setting — show the count, show a dot, or hide it — which applies to the app icon badge, feeds list, and widgets
Sped up Today and unread count queries
Fixed bug where the timeline selection was cleared when using the left arrow or shift-tab to go back to the feeds list (when multiple columns are showing)
Changed the selection color in the feeds list to blue when it has keyboard focus and multiple columns are showing
Fixed timeline text sometimes showing white on the gray selection background
Stopped the scroll animation when restoring the selection in the feeds list and timeline
Changed sort-by-feed to sort feed names with numbers by value — “Episode 2” comes before “Episode 10”
Fixed bug where YouTube embeds in articles showed an error instead of playing
Fixed extra whitespace at the end of Slashdot articles and paragraphs running together
Added support for the instapaper_ignore class — elements marked with it are now removed from articles
Added support for Substack-style footnotes
Improved CJK text rendering in the article view by adding text-autospace
Changed tabs in pre and code elements in articles to display as four spaces
Improved font sizing and fixed superscript orphans in table cells in the Tiqoe Dark theme
Fixed horizontal overflow of WordPress Math blocks and SVGs in the Tiqoe Dark theme
Fixed parsing of RSS feed titles when a feed contains a textinput section (Slashdot, for instance)
Fixed Slashdot feed detection (for Slashdot special cases) when the feed comes through a proxy such as FeedBurner
Improved finding feeds in a page by skipping links to PDFs, movies, and other files that can’t be feeds
Improved finding feeds in a page by skipping links to X, Twitter, Facebook, and Instagram
Changed finding a feed to use the redirected-to URL
Fixed bug where some sites with “youtube” in their names were treated as YouTube
Offered Update Credentials in the account error alert for all username and password accounts, not just Feedbin
Filled in the API URL when editing a FreshRSS account’s credentials
Removed a newly added account when its credentials can’t be saved to the keychain
Stopped account sheets from being swiped away while they’re working
Added up to 500 characters of the HTTP error response body to Error Log entries
Trimmed spaces from folder names when adding a folder

Changes since 7.2 (7220):

Fixed bug on iPad where fullscreen YouTube videos were black with audio only
Fixed bug where embedded videos with no set height — such as Inoreader’s YouTube player — collapsed to a short strip

### 7.2 build 7220 10 Oct 2026 - branch: main tag: iOS-7.2-7220

Fixed bug where Add Feed lost the typed URL and title after choosing a folder
Offered Update Credentials in the account error alert for all username and password accounts, not just Feedbin
Filled in the API URL when editing a FreshRSS account’s credentials
Removed a newly added account when its credentials can’t be saved to the keychain
Stopped account sheets from being swiped away while they’re working
Showed unavailable rows in Add Account and the Add Feed folder picker as disabled
Trimmed spaces from folder names when adding a folder
Fixed timeline text sometimes showing white on the gray selection background
Stopped the scroll animation when restoring the selection in the feeds list and timeline
Changed sort-by-feed to sort feed names with numbers by value — “Episode 2” comes before “Episode 10”
Improved finding feeds in a page by skipping links to X, Twitter, Facebook, and Instagram, and links to files with uppercase extensions or URL queries (such as .PDF or .jpg?w=600)
Fixed bug where some sites with “youtube” in their names were treated as YouTube
Fixed Slashdot feed detection (for Slashdot special cases) when the feed comes through a proxy such as FeedBurner
Changed VoiceOver to say “unread” for unread counts shown as dots
Added VoiceOver labels and values for the Settings pop-up buttons
Told VoiceOver which folder is selected in the Add Feed folder picker

### 7.2 build 7218 6 Oct 2026 - branch: main tag: iOS-7.2-7218

Added unread count display setting — show the count, show a dot, or hide it — which applies to the app icon badge, feeds list, and widgets
Fixed bug where the timeline selection was cleared when using the left arrow or shift-tab to go back to the feeds list (when multiple columns are showing)
Changed the selection color in the feeds list to blue when it has keyboard focus and multiple columns are showing
Fixed bug where YouTube embeds in articles showed an error instead of playing
Fixed extra whitespace at the end of Slashdot articles and paragraphs running together
Fixed parsing of RSS feed titles when a feed contains a textinput section (Slashdot, for instance)
Added support for the instapaper_ignore class — elements marked with it are now removed from articles
Added support for Substack-style footnotes
Improved CJK text rendering in the article view by adding text-autospace
Changed tabs in pre and code elements in articles to display as four spaces
Improved finding feeds in a page by skipping links to PDFs, movies, and other files that can’t be feeds
Changed finding a feed to use the redirected-to URL
Improved font sizing and fixed superscript orphans in table cells in the Tiqoe Dark theme
Fixed horizontal overflow of WordPress Math blocks and SVGs in the Tiqoe Dark theme
Changed the Tiqoe Dark theme to hide the PBS NewsHour funding invite in Reader View
Sped up Today and unread count queries
Added up to 500 characters of the HTTP error response body to Error Log entries

### 7.1.4 build 7213 18 Sep 2026 - branch: main tag: iOS-7.1.4-7213

This was originally a TestFlight release. It was submitted to the App Store as the 7.1.4 release version on 20 Sep 2026.

Changes since 7.1.3:

Fixed bug where read and starred statuses could stop syncing once more than 999 of them were queued (Feedbin, Feedly, NewsBlur, Reader API)
Kept syncing read and starred statuses even when sending article content fails
Kept fetching articles after an error sending statuses, and kept sending the rest of the statuses after one batch of them fails
Stopped repeatedly reauthorizing a Feedly token the server has rejected
Fixed bug where some FreshRSS, BazQux, Inoreader, and The Old Reader articles could never be marked read or starred on the server
Fixed bug where a feed could disappear during syncing when its folder is missing locally (Feedbin and Reader API)
Fixed bug where syncing could skip some folders (Feedbin and Reader API)
Fixed bug where an interrupted sync could cause articles to be skipped (Feedbin and Reader API)
Fixed bug where dates from servers could fail to parse under some device languages
Fixed bug where iCloud syncing could stall on a batch the server considers too large
Fixed potential hangs in iCloud syncing
Made push-triggered iCloud syncing work even when notifications aren’t authorized
Showed errors in the Error Log when the database can’t be read or written
Fixed bug where a site asking the app to slow down (429 responses) could slow down refreshing for other sites with similar names
Sped up openrss.org feeds — the app now fetches one feed an hour instead of one feed every 10 hours
Fixed bug where the first refresh after launching could be skipped
Fixed potential hangs while refreshing
Fixed bug where a feed in On My iPhone or On My iPad could fail to update after refreshing
Fixed bug where the article you just selected could be cleared while navigating back
Stopped the article view from storing cookies and other website data on disk — feed content now runs in a private-browsing-like session
Made it so it will download article themes from http and https URLs only, with a maximum download size
Fixed bug where exported OPML could contain characters that make the file invalid
Disabled JavaScript for Slashdot, regardless of the setting, due to dickovers

Changes in this build:

Fixed crashing bug introduced in previous beta

### 7.1.4 build 7212 18 Sep 2026 - branch: main tag: iOS-7.1.4-7212

Disabled JavaScript for Slashdot, regardless of the setting, due to dickovers

### 7.1.4 build 7211 17 Sep 2026 - branch: main tag: iOS-7.1.4-7211

Fixed bug where read and starred statuses could stop syncing once more than 999 of them were queued (Feedbin, Feedly, NewsBlur, Reader API)
Kept syncing read and starred statuses even when sending article content fails
Kept fetching articles after an error sending statuses, and kept sending the rest of the statuses after one batch of them fails
Stopped repeatedly reauthorizing a Feedly token the server has rejected
Fixed bug where some FreshRSS, BazQux, Inoreader, and The Old Reader articles could never be marked read or starred on the server
Fixed bug where a feed could disappear during syncing when its folder is missing locally (Feedbin and Reader API)
Fixed bug where syncing could skip some folders (Feedbin and Reader API)
Fixed bug where an interrupted sync could cause articles to be skipped (Feedbin and Reader API)
Fixed bug where dates from servers could fail to parse under some device languages
Fixed bug where iCloud syncing could stall on a batch the server considers too large
Fixed potential hangs in iCloud syncing
Made push-triggered iCloud syncing work even when notifications aren’t authorized
Showed errors in the Error Log when the database can’t be read or written
Fixed bug where a site asking the app to slow down (429 responses) could slow down refreshing for other sites with similar names
Sped up openrss.org feeds — the app now fetches one feed an hour instead of one feed every 10 hours
Fixed bug where the first refresh after launching could be skipped
Fixed potential hangs while refreshing
Fixed bug where a feed in On My iPhone or On My iPad could fail to update after refreshing
Fixed bug where the article you just selected could be cleared while navigating back
Stopped the article view from storing cookies and other website data on disk — feed content now runs in a private-browsing-like session
Made it so it will download article themes from http and https URLs only, with a maximum download size
Fixed bug where exported OPML could contain characters that make the file invalid

### 7.1.4 build 7210 27 Aug 2026 - branch: main tag: iOS-7.1.4-7210

Fixed bug restoring sidebar width on iPad

### 7.1.4 build 7209 26 Aug 2026 - branch: main tag: iOS-7.1.4-7209

Fixed bug where article text could overlap the article’s top image in some feeds, including Gear Patrol’s

### 7.1.4 build 7208 25 Aug 2026 - branch: main tag: iOS-7.1.4-7208

Fix bug restoring timeline width on iPad

### 7.1.3 build 7206 16 Aug 2026 - branch: main tag: iOS-7.1.3-7206

This was originally a TestFlight release. It was submitted to the App Store as the 7.1.3 release version on 22 Aug 2026.

Changes since 7.1.2:

Overhauled Feedly syncing to prevent the request floods that could get users temporarily banned — syncing pauses when Feedly reports rate limiting, fetches only what changed since the last sync, caps article downloads per refresh, and directly refreshes a few feeds each sync to backfill articles missing from Feedly’s aggregate stream
Fixed the Feedly mark-as-read backlog that could grow forever and re-send the same statuses — sent statuses are recorded as they succeed, and statuses Feedly can no longer accept (articles past its 31-day marker limit) are dropped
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
Fixed iCloud sync progress leaks that left refresh wrongly showing as in progress
Fixed bugs in Feedbin, Feedly, NewsBlur, and Reader API accounts where a status refresh could briefly revert just-made read and starred changes
Fixed bug where sending an article’s read status could delete its queued starred status
Made statuses queued when the app was killed get sent at next launch
Fixed bug where a feed could show a phantom unread count that came back after reading articles in other feeds
Fixed bug where feeds could lose their names and display as Untitled
Preserved custom feed titles from imported OPML across refreshes
Repaired a feed’s stored ID when a sync service reports a different authoritative one
Allowed accounts with the same username on different servers
Showed the account name and type in sync error messages, and stopped showing sync decoding errors as theme import errors
Fixed bug where refreshing on return to foreground could fail with timeouts for every feed when networking wasn't ready yet
Stopped skipping feeds on the next refresh when the previous attempt failed with a connectivity error
Stopped caching failed downloads, so retrying a feed right after a timeout tries the network instead of reporting the feed not found
Fixed bug where a download callback that started a new download of the same URL was silently dropped
Used a browser user-agent string for image and theme downloads
Fixed bug where finishing a refresh could wrongly complete unrelated Activity Log activities, such as an in-progress feed subscribe
Fixed feed discovery bugs caused by slashes in unquoted HTML attribute values
Added a feed-finding special case for relay.fm/blog
Supported Atom xml:base for resolving relative URLs
Extracted the article body from feeds that put a full HTML page in an article
Kept the current article when adding a feed — showing the Add Feed sheet no longer clears the selection
Updated smart feed unread counts on app activation and at the day change
Removed punctuation and symbols when indexing search text, so words in curly quotes (for instance) are findable
Scrolled the selected timeline item fully into view when it was only partially visible
Fixed bug where timeline rows could collapse to a single truncated line for both title and body, ignoring the number-of-lines setting
Fixed bug where the date could be clipped in timeline rows with no feed name or byline
Fixed bugs where timeline rows could stop responding to taps
Fixed bug where the timeline could briefly show large titles in the navigation bar
Fixed bug where feeds-list rows could overlap or cover the wrong row when toggling Hide Read Feeds
Fixed bug where the feeds list could select or scroll to the wrong row after the feeds list changed
Fixed feeds list animation glitches with disclosure triangles and unread counts
Made tapping the already-selected feed navigate to it again
Made go-to-feed work when the feed is filtered out of the feeds list
Made dragging a feed from account to account a copy rather than a move, matching the Mac version
Fixed bugs where articles could open scrolled to the middle instead of the top — reader view articles, and articles opened via Handoff or deep links
Fixed article layout issues caused by running the layout script twice
Recovered from WebKit content-process termination, so articles no longer come up blank after the system reclaims the web views
Fixed text selection in a footnote within a footnote
Fixed mailto links that were already percent-encoded showing a literal %20 in the subject line
Preserved the aspect ratio of fixed-size iframes when the article width shrinks them
Hid Mailchimp newsletter social icon walls and social-share icon blocks whose unsized SVG icons rendered at full width
Sized inline SVG icons that depend on stripped stylesheets — Tailwind classes and Material for MkDocs markup
Zeroed negative side margins on tables so they stay inside the article
Kept absolutely positioned feed content from escaping the article body and overlapping the title
Hid the Slashdot discussion iframe that showed a cookie-consent banner in the article view
Made tapping an image that’s a link open the link instead of zooming the image — tapping a plain image still zooms it, and tapping the feed icon opens Feed Info
Fixed blank screen after dismissing a full-screen image
Fixed bug where a slow image download could open the image viewer after you’d left the article
Stopped taps on an embedded video’s controls from opening the video URL in a browser
Fixed crash when entering fullscreen video while the article was re-rendered or swiped away
Fixed crash when swiping between articles
Added a special case for blog.naver.com to Reader View
Fixed bug where the Reader View button could disappear from the article toolbar
Reduced the flash of white when opening an article link in the in-app browser in dark mode
Fixed bug where opening the app from a notification could fight with state restoration at launch
Saved and restored the timeline width between runs on iPad
Fixed arrow-key navigation between panels in two-panel and collapsed layouts
Made the l key respect the setting for confirming mark-all-read
Added a Clean Up keyboard shortcut
Fixed the Mark All as Read confirmation appearing centered when triggered by keyboard shortcut
Fixed crash when ending a search while the split view expands (iPad)
Fixed crash adding a feed when search is showing
Replaced the legacy Add Feed Siri intent with an App Intent so it appears in Shortcuts again
Shared the article URL as the primary share-sheet item so Shortcuts receives input
Replaced the share extension’s form with a custom form
Fixed Handoff showing “No selection” after the source device was locked
Handed off the web page instead of the article while the in-app browser is open
Made VoiceOver announce the article-view feed icon as a Get Feed Info button

Changes in this build:

Fixed bug where feeds could lose their names and display as Untitled
Fixed crash in the feeds list triggered by two folders with the same name
Fixed crash adding a feed when search is showing
Fixed bug where timeline rows could stop responding to taps
Fixed bug where the feeds list could select/scroll to the wrong row after feeds list changed
Fixed feeds list animation glitches with disclosure triangles and unread counts

### 7.1.3 build 7205 11 Aug 2026 - branch: main tag: iOS-7.1.3-7205

Fixed bug where feeds-list rows could overlap or cover the wrong row when toggling Hide Read Feeds
Fixed bug where a feed could show a phantom unread count that came back after reading articles in other feeds
Fixed bug where refreshing on return to foreground could fail with timeouts for every feed when networking wasn't ready yet
Stopped skipping feeds on the next refresh when the previous attempt failed with a connectivity error
Hid the Slashdot discussion iframe that showed a cookie-consent banner in the article view

### 7.1.3 build 7204 10 Aug 2026 - branch: main tag: iOS-7.1.3-7204

Fixed crash (again) when entering fullscreen video while the article changed or was swiped away
Fixed bug where the timeline could slide under the sidebar and get clipped when columns were resized (iPad)
Fixed bug where the Reader View button could disappear from the article toolbar
Fixed bug where article titles, author names, and feed names from FreshRSS could show full-width versions of & < >
Reverted the prominent style for the filter buttons from build 7203

### 7.1.3 build 7203 7 Aug 2026 - branch: main tag: iOS-7.1.3-7203

Use prominent style for the filter buttons when they are on

### 7.1.3 build 7202 7 Aug 2026 - branch: main tag: iOS-7.1.3-7202

Fixed bug where timeline rows on iPad could stop responding to taps
Fixed bug where timeline rows could collapse to a single truncated line for both title and body, ignoring the number-of-lines setting
Fixed bug where the date could be clipped in timeline rows with no feed name or byline
Fixed crash when ending a search while the split view expands (iPad)
Fixed crash when swiping between articles
Fixed bug where a video playing fullscreen could break the article view when the article re-rendered
Reduced the flash of white when opening an article link in the in-app browser in dark mode
Fixed bug where finishing a refresh could wrongly complete unrelated Activity Log activities, such as an in-progress feed subscribe
Stopped caching failed downloads, so retrying a feed right after a timeout tries the network instead of reporting the feed not found
Fixed bug where a download callback that started a new download of the same URL was silently dropped

### 7.1.3 build 7200 3 Aug 2026 - branch: main tag: iOS-7.1.3-7201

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
Fixed iCloud sync progress leaks that left refresh wrongly showing as in progress
Fixed bugs in Feedbin, Feedly, NewsBlur, and Reader API accounts where a status refresh could briefly revert just-made read and starred changes
Fixed bug where sending an article’s read status could delete its queued starred status
Made statuses queued when the app was killed get sent at next launch
Repaired a feed’s stored ID when a sync service reports a different authoritative one
Allowed accounts with the same username on different servers
Showed the account name and type in sync error messages, and stopped showing sync decoding errors as theme import errors
Fixed feed discovery bugs caused by slashes in unquoted HTML attribute values
Supported Atom xml:base for resolving relative URLs
Preserved custom feed titles from imported OPML across refreshes
Added a feed-finding special case for relay.fm/blog
Extracted the article body from feeds that put a full HTML page in an article
Used a browser user-agent string for image and theme downloads
Removed punctuation and symbols when indexing search text, so words in curly quotes (for instance) are findable
Updated smart feed unread counts on app activation and at the day change
Added a special case for blog.naver.com to Reader View
Preserved the aspect ratio of fixed-size iframes when the article width shrinks them
Hid Mailchimp newsletter social icon walls and social-share icon blocks whose unsized SVG icons rendered at full width
Sized inline SVG icons that depend on stripped stylesheets — Tailwind classes and Material for MkDocs markup
Zeroed negative side margins on tables so they stay inside the article
Kept absolutely positioned feed content from escaping the article body and overlapping the title
Fixed text selection in a footnote within a footnote
Fixed mailto links that were already percent-encoded showing a literal %20 in the subject line
Fixed Handoff showing “No selection” after the source device was locked
Handed off the web page instead of the article while the in-app browser is open
Made tapping an image that’s a link open the link instead of zooming the image — tapping a plain image still zooms it, and tapping the feed icon opens Feed Info
Fixed blank screen after dismissing a full-screen image
Fixed bug where a slow image download could open the image viewer after you’d left the article
Stopped taps on an embedded video’s controls from opening the video URL in a browser
Fixed bugs where articles could open scrolled to the middle instead of the top — reader view articles, and articles opened via Handoff or deep links
Recovered from WebKit content-process termination, so articles no longer come up blank after the system reclaims the web views
Fixed article layout issues caused by running the layout script twice
Fixed bug where the timeline could briefly show large titles in the navigation bar
Kept the current article when adding a feed — showing the Add Feed sheet no longer clears the selection
Fixed bug where opening the app from a notification could fight with state restoration at launch
Scrolled the selected timeline item fully into view when it was only partially visible
Made tapping the already-selected feed navigate to it again
Made go-to-feed work when the feed is filtered out of the feeds list
Fixed arrow-key navigation between panels in two-panel and collapsed layouts
Saved and restored the timeline width between runs on iPad
Made the l key respect the setting for confirming mark-all-read
Added a Clean Up keyboard shortcut
Fixed the Mark All as Read confirmation appearing centered when triggered by keyboard shortcut
Made dragging a feed from account to account a copy rather than a move, matching the Mac version
Replaced the legacy Add Feed Siri intent with an App Intent so it appears in Shortcuts again
Shared the article URL as the primary share-sheet item so Shortcuts receives input
Replaced the share extension’s form with a custom form
Made VoiceOver announce the article-view feed icon as a Get Feed Info button

### 7.1.2 build 7112 25 July 2026 - branch: main tag: iOS-7.1.2-7112

This was originally a TestFlight release. It was submitted to the App Store as the 7.1.2 release version on 2 Aug 2026.

Changes since 7.1.1:

Fixed bug where code inside a quoted attribute value (such as a `srcset` media query containing `>=`) could appear in place of the article summary in the timeline
Fixed bug where a title containing a “<” that didn’t begin an HTML tag was truncated
Made `<abbr>` and other attributed title tags — including tags with uppercase letters — render as text instead of raw markup (in article titles)
Fixed bug where zero-width joiner entities (`&zwj;` and `&zwnj;`) weren’t decoded
Fixed bug where iframes (such as Apple Podcasts embeds) with a unit in the height attribute were sized incorrectly
Prevented article web content from navigating away, via JavaScript, to a full webpage in the detail view
Used a WebKit user-agent string (with NetNewsWire as the app name) for web content shown in the app
Switched the reader view button to an SF Symbol
Switched, when in compact mode, to standard selection colors and to full-bleed selection in the timeline
Fixed bug where the Next Unread button was enabled when the only unread article was the one already selected
Fixed bug where Reader API accounts (like FreshRSS) could stop syncing — authentication tokens are now refreshed as needed, and a refresh continues even when sending article statuses fails
Restored human-readable CloudKit error messages
Started sending queued article statuses in the background on mark-all-read, so you return to the feeds list right away instead of waiting
Stopped waiting for an initial refresh to finish before closing the add-account screen — the account appears right away
Made GitHub links in Settings open in the GitHub app when it’s installed
Used the Safari icon instead of a globe to match other open-in-browser commands
Fixed bug where the timeline scroll position was yanked back repeatedly while scrolling during a refresh
Fixed bug where confirming Mark All as Read and then quickly tapping a different folder marked the wrong folder’s articles as read
Made the Toggle Reader View keyboard shortcut (Shift-Cmd-R) work — and show in the shortcuts list — no matter which pane has focus
Fixed bug where subscribing in a Feedly account using a home page URL sometimes failed to find the feed — when Feedly search comes up empty, the app now finds the feed itself and tries again
Made updating unread counts for folders more efficient — coalesce calculations instead of once per feed

Changes in this build:

Fixed bug where the timeline scroll position was yanked back repeatedly while scrolling during a refresh
Fixed bug where confirming Mark All as Read and then quickly tapping a different folder marked the wrong folder’s articles as read
Made the Toggle Reader View keyboard shortcut (Shift-Cmd-R) work — and show in the shortcuts list — no matter which pane has focus
Fixed bug where subscribing in a Feedly account using a home page URL sometimes failed to find the feed — when Feedly search comes up empty, the app now finds the feed itself and tries again
Made updating unread counts for folders more efficient — coalesce calculations instead of once per feed

### 7.1.2 build 7110 24 July 2026 - branch: main tag: iOS-7.1.2-7110

Fixed bug where code inside a quoted attribute value (such as a `srcset` media query containing `>=`) could appear in place of the article summary in the timeline
Fixed bug where a title containing a “<” that didn’t begin an HTML tag was truncated
Made `<abbr>` and other attributed title tags — including tags with uppercase letters — render as text instead of raw markup (in article titles)
Fixed bug where zero-width joiner entities (`&zwj;` and `&zwnj;`) weren’t decoded
Fixed bug where iframes (such as Apple Podcasts embeds) with a unit in the height attribute were sized incorrectly
Prevented article web content from navigating away, via JavaScript, to a full webpage in the detail view
Used a WebKit user-agent string (with NetNewsWire as the app name) for web content shown in the app
Switched the reader view button to an SF Symbol
Switched, when in compact mode, to standard selection colors and to full-bleed selection in the timeline
Fixed bug where the Next Unread button was enabled when the only unread article was the one already selected
Fixed bug where Reader API accounts (like FreshRSS) could stop syncing — authentication tokens are now refreshed as needed, and a refresh continues even when sending article statuses fails
Restored human-readable CloudKit error messages
Started sending queued article statuses in the background on mark-all-read, so you return to the feeds list right away instead of waiting
Stopped waiting for an initial refresh to finish before closing the add-account screen — the account appears right away
Made GitHub links in Settings open in the GitHub app when it’s installed
Used the Safari icon instead of a globe to match other open-in-browser commands

### 7.1.1 build 7107 29 June 2026 - branch: main tag: iOS-7.1.1-7107

This was originally a TestFlight release. It was submitted to the App Store as the 7.1.1 release version on 30 June 2026.

Changes since 7.1:

Handled Reddit’s new rate limiting (one feed per minute) by refreshing just one Reddit feed — the least-recently-checked one — per refresh session
Stopped scaling up small feed images — the blurriness is worse than the smallness
Fixed bug where transparent pixels in a feed icon were counted as black when picking a background color
Fixed text contrast bug when swiping an article in the timeline

### 7.1 build 7105 23 June 2026 - branch: main tag: iOS-7.1-7105

This was originally a TestFlight release. It was submitted to the App Store as the 7.1 release version on 26 June 2026.

Changes since 7.0.6:

Added Activity Log to Settings. It shows what the app has been doing <https://netnewswire.com/help/activity-log.html>
Added Current Activity — open via new icon lower-left on Feeds screen. It shows what the app is doing right now <https://netnewswire.com/help/current-activity.html>
Added Account Stats to Settings. It shows per-account article and status counts and database sizes, and includes a Vacuum Databases button <https://netnewswire.com/help/account-stats.html>
Added 🦖 Dinosaurs to Settings. It lists feeds that haven’t published in a while (you pick the number of months) <https://netnewswire.com/help/dinosaurs.html>
Made timeline scrolling faster and smoother
Started deleting feeds and folders optimistically from iCloud — the sidebar updates immediately instead of waiting for the server
Fixed bug where iCloud feed renames could fail on transient network errors — they’re now retried
Started backing off Feedly status sync to 30 minutes between checks when the last sync had no changes, and waking it immediately when you mark articles read or unread
Started handling transient feed-refresh failures (DNS, certificate, etc.) by retrying after a few hours instead of treating them as permanent failures
Fixed bug parsing feeds where a title (or other tag) without a prefix appears inside a namespaced section (`<s:variant>`, for instance)
Fixed bug where feed icons didn’t always appear promptly in the sidebar
Added more trackers to the block list
Started saving the response code for 4xx and 5xx responses so the error log shows the right info
Moved the Confirm Mark All as Read setting to Timeline settings, where it belongs
Fixed bug where the share sheet could get stuck after switching to another app and back
Fixed image-viewer layout so the close and share buttons line up correctly on iPad
Replaced Helvetica with the system font in the timeline subtitle
Reduced disk writes while syncing article statuses
Added contextual menus to copy the home page URL and feed URL in the feed inspector
Added an accessibility action to expand and collapse folders on the Feeds screen
Fixed bug (introduced in 7.0.6) where newly-arrived articles weren’t added to the search index
Fixed a memory leak
Fixed a crash during article page transitions
Fixed a crash when dismissing the search bar on iOS 26
Fixed a navigation-bar crash on iOS 26
Fixed a crash caused by a dangling reference
Fixed a crash that could happen when deleting Feedly folders
Fixed a crash that could happen when building notification thumbnails
Fixed a memory use issue with marking read/unread/starred/unstarred
Fixed a hang that could happen when encoding widget data

Changes since 7104:

Exclude dinosaurs that have no articles in the database — we might just not have those articles yet

### 7.1 build 7104 22 June 2026 - branch: main tag: iOS-7.1-7104

Made timeline scrolling faster and smoother
Fixed bug (introduced in 7.0.6) where newly-arrived articles weren’t added to the search index
Fixed a memory leak

### 7.1 build 7103 18 June 2026 - branch: main tag: iOS-7.1-7103

Added contextual menus to copy the home page URL and feed URL in the feed inspector
Added an accessibility action to expand and collapse folders on the Feeds screen
Added more detail to the Activity Log: download sizes for image and HTML‑metadata downloads, and a note when a download was served from the cache (instead of over the web)

### 7.1 build 7102 16 June 2026 - branch: main tag: iOS-7.1-7102

Added more activities and detail to the Activity Log and Current Activity screens
Fixed a performance issue with the Activity Log
Fixed a memory use issue with marking read/unread/starred/unstarred
Reduced disk writes while syncing article statuses
Fixed a hang that could happen when encoding widget data
Fixed a crash that could happen when deleting Feedly folders
Fixed a crash that could happen when building notification thumbnails

### 7.1 build 7101 12 June 2026 - branch: main tag: iOS-7.1-7101

Changes since 7.0.6:

Added Activity Log to Settings. It shows what the app has been doing <https://netnewswire.com/help/activity-log.html>
Added Current Activity — open via new icon lower-left on Feeds screen. It shows what the app is doing right now <https://netnewswire.com/help/current-activity.html>
Added Account Stats to Settings. It shows per-account article and status counts and database sizes, and includes a Vacuum Databases button <https://netnewswire.com/help/account-stats.html>
Added 🦖 Dinosaurs to Settings. It lists feeds that haven’t published in a while (you pick the number of months) <https://netnewswire.com/help/dinosaurs.html>
Started deleting feeds and folders optimistically from iCloud — the sidebar updates immediately instead of waiting for the server
Fixed bug where iCloud feed renames could fail on transient network errors — they’re now retried
Started backing off Feedly status sync to 30 minutes between checks when the last sync had no changes, and waking it immediately when you mark articles read or unread
Started handling transient feed-refresh failures (DNS, certificate, etc.) by retrying after a few hours instead of treating them as permanent failures
Fixed bug parsing feeds where a title (or other tag) without a prefix appears inside a namespaced section (`<s:variant>`, for instance)
Fixed bug where feed icons didn’t always appear promptly in the sidebar
Added more trackers to the block list
Started saving the response code for 4xx and 5xx responses so the error log shows the right info
Moved the Confirm Mark All as Read setting to Timeline settings, where it belongs
Fixed bug where the share sheet could get stuck after switching to another app and back
Fixed image-viewer layout so the close and share buttons line up correctly on iPad
Replaced Helvetica with the system font in the timeline subtitle
Fixed a crash during article page transitions
Fixed a crash when dismissing the search bar on iOS 26
Fixed a navigation-bar crash on iOS 26
Fixed a crash caused by a dangling reference

### 7.0.6 build 7058 23 May 2026 — branch: main tag: iOS-7.0.6-7058

This was originally a TestFlight release. It was submitted to the App Store as the 7.0.6 release version on 26 May 2026.

Changes in this build:

Fixed bug, introduced in the previous beta, where the bottom of the article view could turn low-res and weird

Changes since 7.0.5:

Made timeline fetches faster
Improved footnote layout in the article view
Lowered memory use by shrinking the Downloader cache
Fixed bug where the scroll edge effect could obscure the bottom of the fullscreen article view
Fixed iPhone crash when going to Next Unread across feeds
Fixed crash when changing articles during a page transition
Fixed WebKit crash with fullscreen video content
Fixed layout-loop crash in the timeline
Fixed crash when dismissing an article view while toolbars were animating
Lowered the minimum time between feed refreshes from 29 minutes to 9 minutes
Started respecting Cache-Control headers (when present) for minimum time between feed refreshes (with a limit of 5 hours as the maximum minimum)

### 7.0.6 build 7056 22 May 2026 — branch: main tag: iOS-7.0.6-7056

Fixed bug where the scroll edge effect could obscure the bottom of the fullscreen article view
Fixed iPhone crash when going to Next Unread across feeds
Fixed crash when changing articles during a page transition
Fixed WebKit crash with fullscreen video content
Fixed layout-loop crash in the timeline
Fixed crash when dismissing an article view while toolbars were animating
Lowered memory use by shrinking the Downloader cache
Lowered the minimum time between feed refreshes from 29 minutes to 9 minutes
Started respecting Cache-Control headers (when present) for minimum time between feed refreshes (with a limit of 5 hours as the maximum minimum)

### 7.0.6 build 7055 29 Apr 2026 — branch: main tag: iOS-7.0.6-7055

Made timeline fetches faster by making a schema change (authors are now stored in an authors column instead of in a separate table)

### 7.0.5 build 7053 27 Apr 2026 — branch: main tag: iOS-7.0.5-7053

This was originally a TestFlight release. It was submitted to the App Store as the 7.0.5 release version on 28 April 2026.

Changes in this build:

Added notifications settings feature — long-press on an account in the Feeds list, choose Notifications, then toggle notifications per feed
Fixed a bug where FreshRSS feed settings could get messed up. (This should heal itself, though not necessarily instantly)
Made timeline fetches faster and use less memory for articles
Added additional database cleanup code at startup — now gets rid of unused author data
Reverted a webview-cache-emptying change (in 7051) that triggered an intermittent bug where the article view could be blank

Changes since 7.0.4:

Added notifications settings feature — long-press on an account in the Feeds list, choose Notifications, then toggle notifications per feed
Fixed a bug that could cause the timeline to always be empty even though there are unread counts in the sidebar
Started using feed images as specified in the feed. We used to not do this because these weren’t likely to be square, and the app wants square images. It appears these days that those images do tend to be square. Note: due to caching, this change will happen gradually, over several days and weeks
Added Biblioteca, Tiqoe Dark, and Verdana Revival themes
Fixed a bug where FreshRSS feed settings could get messed up. (This should heal itself, though not necessarily instantly)
Made timeline fetches faster and use less memory for articles
Made various other string manipulation functions faster that are used in generating timeline cells (scrolling performance enhancement)
Added additional database cleanup code at startup — now gets rid of unused author data
Fixed bug generating feed image thumbnail when image is indexed-color 4-bit palette .ico (Club iGen icon, for instance)
Made images in the timeline always use aspect-fit
Replaced C-based Markdown renderer/parser with safer Swift-based parser/renderer
Replaced C-based date parser with safer Swift-based parser (which is also an order of magnitude faster)
Started handling dates like 2020/1/10 in the date parser (even though those dates are invalid, they appear in the wild)
Started handling non-valid two-digit years in pubDate — they would be parsed as (for instance) the year 26 instead of 2026, and now they’re parsed as 2026
Replaced C and Objective-C XML and HTML parsers (RSS, Atom, OPML, page metadata, page links) with safer Swift-based parsers (which are also faster)
Removed dependency on libxml2
Replaced C code to strip HTML with safer Swift code (which is faster)
Replaced Objective-C code to decode entities with faster Swift code
Turned off autocorrection for several username fields in various account settings
Fixed a bug in the sidebar where the wrong background colors could appear at top and bottom of the screen
Fixed a fullscreen article view bug on Pro Max iPhones
Fixed bug with fullscreen articles not expanding to cover the bottom toolbar
Expanded the hit detection area for the reader view button
Fixed bug with layout of the Sync Content of Unread Articles setting in iCloud account settings

### 7.0.5 build 7052 24 Apr 2026 — branch: main tag: iOS-7.0.5-7052

Fixed a bug that could cause the timeline to always be empty (on iOS) even though there are unread counts in the sidebar
Made the date parser a little faster (which makes the feed parsers a little faster)

### 7.0.5 build 7051 23 Apr 2026 — branch: main tag: iOS-7.0.5-7051

Started using feed images as specified in the feed. We used to not do this because these weren’t likely to be square, and the app wants square images. It appears these days that those images do tend to be square. Note: due to caching, this change will happen gradually, over several days and weeks
Fixed bug generating feed image thumbnail when image is indexed-color 4-bit palette .ico (Club iGen icon, for instance)
Made images in the timeline always use aspect-fit
Improved table rendering in Biblioteca theme
Added some images caches to empty on going to background — should hopefully mean fewer memory-pressure terminations
Started removing some webviews on going to background — also should hopefully mean fewer memory-pressure terminations
Replaced unsafe C-based Markdown renderer/parser with safer Swift-based parser/renderer
Replaced unsafe C-based date parser with safer Swift-based parser (which is also an order of magnitude faster)
Started handling dates like 2020/1/10 in the date parser (even though those dates are invalid, they appear in the wild)
Replaced unsafe C and Objective-C XML and HTML parsers (RSS, Atom, OPML, page metadata, page links) with safer Swift-based parsers (which are also faster)
Removed dependency on libxml2
Replaced unsafe C code to strip HTML with safer Swift code (which is faster)
Replaced Objective-C code to decode entities with faster Swift code
Made various other string manipulation functions faster that are used in generating timeline cells (scrolling performance enhancement)
Turned off autocorrection for several username fields in various account settings
Fixed a bug in the sidebar where the wrong background colors could appear at top and bottom of the screen
Fixed a fullscreen article view bug on Pro Max iPhones

### 7.0.5 build 7050 13 Apr 2026 - branch: main tag: iOS-7.0.5-7050

Fixed bug with fullscreen articles not expanding to cover the bottom toolbar
Expanded the hit detection area for the reader view button
Fixed bug with layout of the Sync Content of Unread Articles setting in iCloud account settings
Added work-around for feeds with non-valid two-digit years in pubDate — they would be parsed as (for instance) the year 26 instead of 2026, and now they’re parsed as 2026
Added Biblioteca, Tiqoe Dark, and Verdana Revival themes

### 7.0.4 build 7047 2 Apr 2026 - branch: main tag: iOS-7.0.4-7047

This was originally a TestFlight release. It was submitted to the App Store as the 7.0.4 release version on 3 April 2026.

Changes in this build:

Made the in-progress mode of the reader view more obvious by using a spinning progress indicator in place of its toolbar icon (while in progress)
Spaced out the article view toolbar items evenly on iOS 17/18 (still grouped on iOS 26)

Changes since 7.0.3:

Made the app run on iOS 17 and iOS 18
Added iCloud setting — turn on/off syncing content of unread articles (the setting itself syncs)
Added iCloud sync feature — Window > iCloud Storage Stats. Allows you to view stats and clean up storage. More details here: <https://netnewswire.com/help/optimize-icloud.html>
Made iCloud start doing weekly cleanups in the background, which will help with syncing performance and with lowering iCloud storage use
Made iCloud better at incremental syncing, so it doesn’t have to start over if it gets interrupted
Added special case for YouTube — don’t put a feed in timeout after a 4xx response. Keep trying. (YouTube feeds have been returning intermittent 4xx responses lately)
Made a change to how images are handled that cuts down on memory and disk use
Improved error messages and error location reporting in the Error Log
Fixed a cause of runaway JavaScript
Made the in-progress mode of the reader view more obvious by using a spinning progress indicator in place of its toolbar icon (when it’s in progress)
Made filter button status display consistent between sidebar and timeline
Fixed bug where settings screen had a cancel button instead of a done button
Made timeline titles avoid hyphenation (almost entirely)

### 7.0.4 build 7046 1 Apr 2026 - branch: main tag: iOS-7.0.4-7046

Made filter button status display consistent between sidebar and timeline and across iOS 17/18/26
Improved error messages and error location reporting in the Error Log
Fixed some layout issues for the timeline toolbar on iOS 17/18
Fixed a cause of runaway JavaScript (that caused at least one user to have to force-quite repeatedly)

### 7.0.4 build 7045 31 Mar 2026 - branch: main tag: iOS-7.0.4-7045

Made the entire timeline row highlight in iOS 17/18 (instead of rounded/inset highlight)
Fixed sidebar appearance in iOS 17
Fixed crash on iOS 17 when bringing up contextual menu in sidebar

### 7.0.4 build 7044 31 Mar 2026 - branch: main tag: iOS-7.0.4-7044

Fixed bug on iOS 17/18 where article content would be active and not blurred behind the navbar
Fixed layout issue on iOS 17/18 in the timeline toolbar
Fixed bug where settings screen had a cancel button instead of a done button
Updated the launch screens to be a plain background so it’s less jarring when the UI appears

### 7.0.4 build 7042 30 Mar 2026 - branch: main tag: iOS-7.0.4-7042

Make the app run on iOS 17 and iOS 18

### 7.0.4 build 7041 29 Mar 2026 - branch: main tag: iOS-7.0.4-7041

Sync the setting for syncing unread content in iCloud
Do incremental syncing with iCloud, so it doesn’t have to start over if it gets interrupted
Add special case for YouTube — don’t put a feed in timeout after a 4xx response. Keep trying. (YouTube feeds have been giving intermittent 4xx responses lately)
Avoid hyphenation (almost entirely) for titles in the timeline

### 7.0.4 build 7040 26 Mar 2026 - branch: main tag: iOS-7.0.4-7040

New iCloud sync feature — Settings > iCloud Storage Stats. Allows you to view stats and clean up storage. More details here: <https://netnewswire.com/help/optimize-icloud.html>
iCloud account now does weekly cleanups in the background, which will help with syncing performance and with lowering iCloud storage use

### 7.0.4 build 7038 19 Mar 2026 - branch: main tag: iOS-7.0.4-7038

Added a new setting for the iCloud account — you can turn on/off syncing the content of unread articles. If you already have an iCloud account, the setting is on, because that’s how it’s been working this whole time. But for future iCloud accounts the settings defaults to off, since it saves so much time and energy. Note: for this setting to really turn off syncing content of unread articles, it needs to be turned off on all your devices running NetNewsWire. Also note: turning this off won’t magically erase the content that’s already been uploaded — that content will still have to sync. It will get cleaned up gradually, in the normal course of things.

### 7.0.3 build 7036 18 Mar 2026 - branch: main tag: iOS-7.0.3-7036 iOS-7.0.3

This was originally a TestFlight build, and then submitted to the App Store.

Fixed bug storing credentials in Keychain when there's a previous item — which could cause authentication issues with syncing systems

### 7.0.2 build 7034 15 Mar 2026 - branch: main tag: iOS-7.0.2-7034

This was originally a TestFlight build, and then submitted to the App Store.

Changes since 7033 TestFlight build:

Fixed a NewsBlur syncing bug that had the app re-sending previously-sent sync statuses to the server, which was wildly inefficent
Added Cache-Control feature: the app is now looking at the max-age and not downloading the feed again before it’s time — but with an important caveat: any max-age beyond five hours is set to five hours. (Our testing shows that lots of sites that use Cache-Control have it misconfigured for their feeds. The largest max-age we’ve seen is one year, and months are not uncommon.)
Added a 29-minute minimum on refresh for any given feed
Moved saving feed settings/metadata to a background thread (super-small performance optimization)

Changes since 7.0.1:

Added a new Error Log screen — see Settings > Troubleshooting > Error Log. It shows errors from refreshing, syncing, keychain, etc. (Note: it probably doesn’t show all possible errors yet. We’re still auditing the code for places to add error logging.)
Further improved the error message reporting for credentials errors
Fixed the missing-endpoint-URL bug with self-hosted sync accounts (FreshRSS most commonly)
Fixed a NewsBlur syncing bug that had the app re-sending previously-sent sync statuses to the server, which was wildly inefficent
Added Cache-Control feature: the app is now looking at the max-age and not downloading the feed again before it’s time — but with an important caveat: any max-age beyond five hours is set to five hours. (Our testing shows that lots of sites that use Cache-Control have it misconfigured for their feeds. The largest max-age we’ve seen is one year, and months are not uncommon.)
Added a 29-minute minimum on refresh for any given feed
Reverted a change where clicking on URLs with #fragment — when they otherwise match the current page URL — would assume an in-page navigation instead of opening in browser. Unfortunately the fragment section is very often not included in the article in the RSS, so we do need to open in browser
Now more aggressively unloading memory on moving to the background
Cut down on amount of disk writes — now storing account and feed settings in SQLite databases instead of in plist files, which is more efficient

### 7.0.2 TestFlight build 7033 14 Mar 2026 - branch: main tag: iOS-7.0.2-7033

Fixed the missing-endpoint-URL bug with self-hosted sync accounts
Reverted a change where clicking on URLs with #fragment — when they match the current page URL — would assume an in-page navigation instead of opening in browser. Unfortunately the fragment section is very often not included in the article in the RSS, so we do need to open in browser

### 7.0.2 TestFlight build 7032 13 Mar 2026 - branch: main tag: iOS-7.0.2-7032

Further improved the error message reporting for credentials errors, to help us get closer to fixing the credentials bugs some people are seeing
Added a new Error Log screen — see Settings > Troubleshooting > Error Log. It shows errors from refreshing, syncing, keychain, etc. (Note: it probably doesn’t show all possible errors yet. We’re still auditing the code for places to add error logging.)

### 7.0.2 TestFlight build 7031 10 Mar 2026 - branch: main tag: iOS-7.0.2-7031

Moved account settings to UserDefaults storage to make it more reliable
Created specific for errors for CredentialError, so we can know better what happened when an error occurs

### 7.0.2 TestFlight build 7030 8 Mar 2026 - branch: main tag: iOS-7.0.2-7030

Fixed (we think) some bugs that showed up as the app forgetting credentials for syncing systems
Fixed, or least cut down on, memory use that was causing more terminations due to memory pressure (now more aggressively unloading memory on moving to the background)
Cut down on amount of disk writes — now storing account and feed settings in SQLite databases instead of in plist files, which is more efficient

### 7.0.1 TestFlight build 7029 3 Mar 2026 - branch: main tag: iOS-7.0.1-7029

Fixed a latency issue when VoiceOver announces status changes from user action in the timeline

Note: this release was submitted to the App Store as the 7.0.1 final release. 4 Mar 2026.

Changes since 7.0:

Fixed several accessibility bugs
Fixed a performance bug with NewsBlur syncing
Fixed bug where the unread circle would take precedence over star in timeline rows
Fixed a bug where you couldn’t swipe back from article view when it was in fullscreen mode
Fixed a crash that could happen when trying to add a folder and none of the active accounts support folders
Fixed a bug where images in the article view could get vertically stretched in some conditions

### 7.0.1 TestFlight build 7028 25 Feb 2026 - branch: main tag: iOS-7.0.1-7028

Fixed accessibility bug where mark read/unread and star/unstarred commands wouldn't provide feedback (now they do)
Fixed accessibility bug where, in the Feeds view, VoiceOver would read "optional feedname" instead of "feedname"

### 7.0.1 TestFlight build 7027 25 Feb 2026 - branch: main tag: iOS-7.0.1-7027

Fixed bug where unread indicator would take precedence over star in timeline rows

### 7.0.1 TestFlight build 7026 18 Feb 2026 - branch: main tag: iOS-7.0.1-7026

Fixed — this time for real, we think — a VoiceOver accessibility issue with the timeline
Fixed a crash that could happen when trying to add a folder and none of the active accounts support folders

### 7.0.1 TestFlight build 7025 17 Feb 2026 - branch: main tag: iOS-7.0.1-7025

Fixed a performance bug with syncing, with sending read status to NewsBlur
Fixed a VoiceOver accessibility bug with the timeline
Fixed a bug where you couldn’t swipe back from article view when it was in fullscreen mode
Fixed a bug where images in the article view could get vertically stretched in some conditions

### 7.0 TestFlight build 7024 3 Feb 2026 - branch: main tag: iOS-7.0-7024

Fixed a crashing bug

### 7.0 TestFlight build 7023 3 Feb 2026 - branch: main tag: iOS-7.0-7023

Fixed — for real this time! — the last and final cause of the restored-to article sometimes getting removed on launch

### 7.0 TestFlight build 7022 2 Feb 2026 - branch: main tag: iOS-7.0-7022

Fixed — again, this time for good, we think! — bugs on Pro Max devices with rotation and timeline selection
Removed latency from the deselection animation on navigating back to the timeline

### 7.0 TestFlight build 7021 1 Feb 2026 - branch: main tag: iOS-7.0-7021

Fixed some UI glitches with timeline cells
Made some performance enhancements in timeline cells
Made sure sidebar shows on first launch on iPad in both orientations
Fixed bug on Pro Max devices where showing sidebar would deselect current article
Fixed — hopefully! — the last causes of the restored-to article getting wiped out on launch

### 7.0 TestFlight build 7020 28 Jan 2026 - branch: main tag: iOS-7.0-7020

Fixed state restoration bug where the restored-to article would animate into view
Made some small performance enhancements for the timeline — coalescing more updates

### 7.0 TestFlight build 7019 27 Jan 2026 - branch: main tag: iOS-7.0-7019

Fixed bug where the timeline unread and star indicators didn't update on status changes
Made the article view button the same color as the other buttons (no longer blue)
Fixed bug on the feeds view where the separator would start at the left edge of the icon instead of the left edge of the text
Fixed bug in Settings > Timeline Layout where cells would briefly appear to overlay when changing settings
Fixed bug in timeline where you couldn’t swipe to star/unstar without tapping the button

### 7.0 TestFlight build 7018 26 Jan 2026 - branch: main tag: iOS-7.0-7018

Fix crash bug — take two! — introduced in 7014

### 7.0 TestFlight build 7016 26 Jan 2026 - branch: main tag: iOS-7.0-7016

Fix crash introduced in the previous build

### 7.0 TestFlight build 7014 26 Jan 2026 - branch: main tag: iOS-7.0-7014

Fixed a bug where swiping multiple cells in the timeline would be just weird. (Technical details for the curious: we switched from UITableView to UICollectionView.)
Fixed — we’re pretty sure — a state restoration bug where the article you were reading could disappear on re-launch
Fixed a bug where separators in the timeline might not start under the text as they should
Fixed a bug where a cell in the timeline might have an icon when it shouldn’t, and vice versa, when that article appears in (for instance) the Today list and then you switch to the actual feed (and vice versa)

### 7.0 TestFlight build 7012 21 Jan 2026 - branch: main tag: iOS-7.0-7012

Fixed a bug that could cause timeline articles to not get updated properly on things like status changes
Fixed a crash that could happen updating timeline articles

### 7.0 TestFlight build 7010 21 Jan 2026 - branch: main tag: iOS-7.0-7010

Fixed two causes of a bug where small images would sometimes display as much larger than they should be
Fixed a bug where NewsBlur wouldn’t display the last update time. It will start doing so after the next time it updates
Fixed a bug where the article that was restored on launch would get cleared out it if it’s not part of the current timeline
Fixed a bug where the next-unread button would still be enabled when there are no unread articles
Fixed super-large titles in several themes
Fixed a bug where the search field would auto-capitalize the first letter
Fixed one cause (hopefully the only one) of a bug where selecting a feed might not show the articles for that feed in the timeline

### 7.0 TestFlight build 7009 21 Jan 2026 - branch: main tag: iOS-7.0-7009

Fixed a crash on changing system text size
Fixed a crash on playing fullscreen video
Fixed a bug where an unnecessary … would be added to titles in the timeline in some circumstances
Gave the search scope bar a translucent background to be more Liquid-Glass-like
Made the timeline navigation bar title and subtitle opt out of dynamic type
Made separators in timeline start under the text instead of under the icon
Fixed a bug where the selected timeline cell would be translucent while the contextual menu appears, which made it impossible to read when it was moved to be layered on top of another cell
Fixed a bug in settings where the text for Add Account button was small for some of the account types

### 7.0 TestFlight build 7008 20 Jan 2026 - branch: main tag: iOS-7.0-7008

Fixed more bugs related to the feeds list
Made performance better during refresh/sync by coalescing updates to the feeds list
Changed the separators on the timeline to not go under the unread/star indicator area
Fixed a timeline cell bug where text would be the wrong color when fully swiped
Fixed a timeline cell bug that could cause incorrect text truncation
Fixed a timeline bug where the selected cell could flash as the feeds list is downloading icons
Fixed a couple spots in user-facing text that refer to "web feed" — now they refer to "feed"
Fixed a couple spots in user-facing text that used ... instead of a single ellipsis character …
Fixed settings bug where the add-Feedbin-account sheet wouldn’t close or wouldn’t close as quickly as expected
Fixed bug where the title of the timeline in the navigation bar could appear as "Timeline" instead of the expected title

### 7.0 TestFlight build 7007 19 Jan 2026 - branch: main tag: iOS-7.0-7007

Fixed a number of bugs related to the feeds list. (Technical details, for the curious: we switched to diffable data sources.)

### 7.0 TestFlight build 7006 18 Jan 2026 - branch: main tag: iOS-7.0-7006

Fixed (we think), again, a crashing bug that could happen on updating the feeds list. (It was fixed in 7004 but reintroduced in 7005.)
Fixed a performance issue when swiping rows in the timeline
Fixed a bug in the timeline where text could be clipped off at the top, particularly accented text
Fixed a bug in Settings where Open Links in NetNewsWire didn’t wrap

### 7.0 TestFlight build 7005 17 Jan 2026 - branch: main tag: iOS-7.0-7005

Fixed a performance issue introduced in the previous (7004) build

### 7.0 TestFlight build 7004 16 Jan 2026 - branch: main tag: iOS-7.0-7004

Fixed — again, we think and hope — the most common crashing bug by far (a bug which happened while updating the Feeds view)
Use large title in navigation bar in Feeds view

### 7.0 TestFlight build 7003 15 Jan 2026 - branch: main tag: iOS-7.0-7003

Fixed (we think) the most common crashing bug by far (a bug which happened while updating the Feeds view)
Added ability to import OPML to FreshRSS account

### 7.0 TestFlight build 7002 14 Jan 2026 - branch: main tag: iOS-7.0-7002

Fixed Feedly syncing — it’s working again
Fixed some timeline text layout issues
Fixed a contextual menu crash
Fixed a crash in springboard widgets
Fixed some widget layout issues

### 7.0 TestFlight build 7001 11 Jan 2026 - branch: main tag: iOS-7.0-7001

Fixed (we think; we hope) a crashing bug that could happen during background feed refresh

### 7.0 TestFlight build 7000 10 Jan 2026 - branch: main tag: iOS-7.0-7000

Adopted Liquid Glass UI
Adopted Swift 6.2 structured concurrency
Enhanced design, performance, and reliability for the springboard widgets
Improved split view state restoration on iPad
Added new movie-credits-style about screen

### 6.2.1 TestFlight build 6206 08 Dec 2025 - branch: release/6.2.1 tag: iOS-6.2.1-6206 — submitted to App Store

Fixed bug, introduced in previous beta, where hide-read-articles settings weren’t working or saving for folders

### 6.2.1 TestFlight build 6205 07 Dec 2025 - branch: release/6.2.1 tag: iOS-6.2.1-6205

Fixed bug where the All Unread feed wouldn't remove read articles on refresh (when the refresh-to-remove-read-articles setting is on)
Fixed split view bug on iPad, introduced in previous beta, where the article view could get extremely narrow

### 6.2.1 TestFlight build 6204 07 Dec 2025 - branch: release/6.2.1 tag: iOS-6.2.1-6204

Fixed navigation bug, introduced in previous beta, where the timeline could appear on tapping next unread when viewing the next unread article requires changing the Feeds view selection
Fixed state restoration bug, introduced in previous beta, where the second run of the app could have everything in the Feeds view collapsed

### 6.2.1 TestFlight build 6203 03 Dec 2025 - branch: release/6.2.1 tag: iOS-6.2.1-6203

Fixed several state restoration bugs
Fixed a crash that could happen on opening a web browser view
Fixed a bug where some users couldn’t select any OPML files (when importing OPML)
Fixed a bug on iPad where the an article would remain displayed after changing selection in the Feeds view

### 6.2 TestFlight build 6202 31 Oct 2025 - branch main tag: iOS-6.2-6202  — submitted as App Store release build 4 Nov 2025

Changed Markdown behavior — it now prefers source:markdown, when present, over description and content:encoded, and renders the Markdown as HTML and uses it as the article body

### 6.2 TestFlight build 6201 30 Oct 2025 - branch main tag: iOS-6.2-6201

Added support for source:markdown to the RSS parser
Added a dotted underline to links in the Sepia theme, to make links more visible

### 6.2 TestFlight build 6200 21 Oct 2025 - branch main tag: iOS-6.2-6200

Made scrolling of the timeline view faster

### 6.2 TestFlight build 6199 19 Oct 2025 - branch: main tag iOS-6.2-6199

New feature: you can now enable/disable JavaScript (in the Settings screen)
Improved http/https caching, reducing bandwidth and battery use
Fixed bug where a feed could be read twice on being added
Fixed bug where the initial download for a new feed didn’t store conditional GET info
Added some special cases where we can and should avoid doing some specific work (such as downloading the home page to find a feed icon)
Worked around a server bug where a server would always respond with a 304 when any conditional GET info is sent (the app drops conditional GET info every 8 days)
Fixed a possible cause of feeds not updating by caching (non-429) 4xx responses for some hours rather than for the duration of the app run
Fixed Atom parser bug with relative URLs
Fixed Atom parser bug where author at root level wasn’t applied to articles
Did a few micro performance optimizations
Fixed bug where contextual menu in timeline could be slow to appear
Fixed a possible cause of app icon unread count badge to be out of date
Fixed bug where timeline text could be truncated early when showing max number of lines in timeline and small text
Fixed a bug where images that are links could get underlined in the default theme
Fixed a bug finding a feed in a page that has no body tag
Fixed bug with some favicons rendering weird, with dark vertical lines. Note: due to caching, the fix may take a few days to take effect
Improved iCloud error dialog
Fixed some cosmetic UI glitches
Removed support for multiple windows

### 6.1.10 TestFlight build 6198 11 Aug 2025 - branch: main tag iOS-6.1.10-6198 — submitted as App Store release build 18 Aug 2025

Replaced BBC in default feeds (for new users) because its feeds have gone wonky. Replaced with Scripting News.

### 6.1.9 AppStore build 6197 13 May 2025 - branch: main tag iOS-6.1.9 (Same build as 6197 TestFlight)

Fixed bug where links in footnotes — in light mode, using the default theme — would be invisible
Fixed double-underlines on 404 Media links
Fixed a number of other small bugs

(Submitted to review 13 May 2025)

### 6.1.9 TestFlight build 6197 9 May 2025 - branch: main tag: iOS-6.1.9-6197

Restore recent changes except for webview changes. Scrolling bug appears to be fixed.

### 6.1.9 TestFlight build 6196 9 May 2025 - branch: main tag: iOS-6.1.9-6196

Revert more recent changes in hopes of fixing the scrolling bug.

### 6.1.9 TestFlight build 6195 8 May 2025 - branch: main tag: iOS-6.1.9-6195

Reverted some webview-related changes — which will hopefully fix the bug, introduced in the previous beta, where you couldn’t scroll an article after re-awakening the app

### 6.1.9 TestFlight build 6194 7 May 2025 - branch: main tag: iOS-6.1.9-6194

Add caching to the downloader (the one that downloads feed icons, favicons, etc.) — make fewer network requests
Work around The Verge’s bug with character encoding

### 6.1.9 TestFlight build 6193 27 April 2025 - branch: main tag: iOS-6.1.9-6193

Fix crash-on-launch bug — take two. Hopefully this will do it. (Since we can’t reproduce it, we can’t know for sure if this will fix it.)

### 6.1.9 TestFlight build 6192 27 April 2025 - branch: main tag: iOS-6.1.9-6192

Fix crash-on-launch bug. (Hopefully fix it, that is — we couldn’t reproduce it, so we can’t be sure)

### 6.1.9 TestFlight build 6191 26 April 2025 - branch: main tag: iOS-6.1.9-6191

Fixed bug where links in footnotes — in light mode, using the default theme — would be invisible
Fixed double-underlines on 404 Media links. (Fixed bug where using <u> tag inside an <a> would cause two underlines.)
Added &smallcircle; to the entities decoder

### 6.1.9 TestFlight build 6190 22 April 2025 — branch: main tag: iOS-6.1.9-6190

Made some external modules internal to the app (RSCore, RSParser).
Added .xctestplan files.

### 6.1.8 TestFlight build 6146 21 Jan 2025 - branch: 6.1.8-ios tag: iOS-6.1.8-6146

Fixed a bug where sometimes feed icons wouldn’t show up until switching screens
Fixed crash in the starred articles widget

### 6.1.8 TestFlight build 6145 18 Jan 2025 - branch: 6.1.8-ios tag: iOS-6.1.8-6145

Improved usability of split view in iPad
Fixed bug where you could get two refresh progress bars at the same time on iPad (one in feeds view toolbar and one in timeline view toolbar)

### 6.1.7 TestFlight build 6144 12 Jan 2025 - branch: 6.1.7-ios tag: iOS-6.1.7-6144

Fix crash on rotation on Max phone when in fullscreen and going from portrait to landscape
Improve the look of tables in the default article theme

### 6.1.7 TestFlight build 6143 11 Jan 2025 - branch: 6.1.7-ios tag: iOS-6.1.7-6143

Made the split view on iPad less obtrusive and hard to use in portrait view
Fixed bug where controls could disappear when not in fullscreen mode

### 6.1.6 App Store build 6142 6 Jan 2025 - branch: 6.1.6-ios tag: iOS-6.1.6-6142

(Releasing build 6142 as App Store release)

Fix a crashing bug that would most commonly appear on closing a web page
Fix weird border issues with widgets
Fix bug updating account and feed names on Feeds screen after names have been edited
Fix a bug where some feeds can be slow to update (drop Cache-Control support except for openrss.org)
Fix display bug with footnote links (remove link underline)
Adopt modern iOS split view

### 6.1.6 TestFlight build 6142 2 Jan 2025 - branch: 6.1.6-ios tag: iOS-6.1.6-6142

Fix a bug where some feeds can be slow to update. (Technical change: drop Cache-Control support except for openrss.org, which requested the support in the first place. Most feed providers aren’t providing intentional Cache-Control headers, it appears, and our continuing Cache-Control support means too-long delays between feed updates in many cases.)

### 6.1.6 TestFlight build 6141 1 Jan 2025 - branch: 6.1.6-ios tag: iOS-6.1.6-6141

Fix bug updating account and feed names on Feeds screen after names have been edited
Fix Go To Feed menu item bug

### 6.1.6 TestFlight build 6140 31 Dec 2024 - branch: 6.1.6-ios tag: iOS-6.1.6-6140

Fix theme importing
Draw account row separators on the Feeds view all the way across the screen

### 6.1.6 TestFlight build 6139 30 Dec 2024 - branch: 6.1.6-ios tag: iOS-6.1.6-6139

Fix display bug with footnote links (remove link underline)
Fix bug with toolbars appearing when fullscreen mode is on
Fix crashing bug on the Settings > Timeline layout view
Make sure Feeds view shows on first run
Add button to articles view that shows/hides timeline when in regular horizontal size class (iPads, mainly)

### 6.1.6 TestFlight build 6138 26 Dec 2024 - branch: 6.1.6-ios tag: iOS-6.1.6-6138

Fix layout issues with widgets — adopt widget API changes from iOS 17

### 6.1.6 TestFlight build 6137 23 Dec 2024 - branch: 6.1.6-ios tag: iOS-6.1.6-6137

Fix bug where next-unread on iPhone would sometimes briefly show the timeline before going to the next article

### 6.1.6 TestFlight build 6136 22 Dec 2024 - branch: 6.1.6-ios tag: iOS-6.1.6-6136

Hopefully fix layoutSubviews crash by switching to the modern three-column split view

### 6.1.5 TestFlight build 6135 16 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6135

Add dark and tinted app icons

### 6.1.5 TestFlight build 6134 15 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6134

Fix crash introduced in previous build (crash on selecting a folder)

### 6.1.5 TestFlight build 6133 14 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6133

Fix bandwidth-use bugs with downloading feed home pages to find feed icons and favicons
Update default theme with enhancements by John Gruber

### 6.1.5 TestFlight build 6132 12 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6132

Restore ability to swipe back from a Safari view (web page view)
Space out requests made to openrss.org
Send user-agent with platform, version, and build to openrss.org (and only to that site)
Cut down on bandwidth use on fetching web page metadata (still more work to do on this one, but this is an improvement)

### 6.1.5 TestFlight build 6131 10 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6131

Fix hanging progress indicator in the Feeds view

### 6.1.5 TestFlight build 6130 9 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6130

Fix crash importing OPML subscriptions

### 6.1.5 TestFlight build 6129 8 Dec 2024 - branch: 6.1.5 tag: iOS-6.1.5-6129

Fix newly-introduced bugs with reporting refresh/sync progress

### 6.1.5 TestFlight build 6128 - 7 Dec 2024

Restore ability to tap on image and view its alt text (as with xkcd, for instance)

### 6.1.5 TestFlight build 6127 - 7 Dec 2024

Fix a crashing bug in `-[UINavigationBar layoutSubviews:]` that started when we built with Xcode 15
Now building with Xcode 16.1

### 6.1.5 TestFlight build 6126 - 4 Dec 2024

Use less bandwidth by respecting Cache-Control headers — skip refreshing feeds that have asked not to be refreshed yet. (This is of course also kind to servers, which is important.)
Fix a potential crashing bug (data race) in the object that stores article status (read/unread, starred/unstarred)

### 6.1.5 TestFlight build 6125 - 4 Dec 2024

Use less bandwidth by respecting Cache-Control headers — skip refreshing feeds that have asked not to be refreshed yet. (This is of course also kind to servers, which is important.)
Fix a potential crashing bug (data race) in the object that stores article status (read/unread, starred/unstarred)

### 6.1.5 TestFlight build 6124 - 21 Mar 2024

Nothing actually changed — this is just because TestFlight expired.

### 6.1.5 TestFlight build 6123 - 21 Dec 2023

Building with Xcode 14.2 on macOS 13 to see if that makes the new-in-iOS-17 crashing bug go away.

### 6.1.5 TestFlight build 6122 - 19 Dec 2023

Remove code for showing Twitter and Reddit deprecation alerts.

Build using Xcode 15.1.

### 6.1.5 TestFlight build 6121 - 29 Sep 2023

Build using Xcode 15 to make sure there are no regressions.

### 6.1.4 TestFlight build 6120 - 1 July 2023

Build using Xcode 14.3.1 so the app won’t crash on launch on iOS 13.

### 6.1.4 TestFlight build 6119 - 30 June 2023

Remove Reddit from Settings. Remove Reddit API code.

### 6.1.3 TestFlight build 6118 - 23 June 2023

Fix release notes URL: it’s now https://github.com/Ranchero-Software/NetNewsWire/releases/

This build was released to the App Store.

### 6.1.3 TestFlight build 6117 - 18 June 2023

Show Reddit shutoff alert to people using Reddit integration.

### 6.1.2 TestFlight build 6116 - 19 Mar 2023

Revise Twitter alert to not mention any dates
Update copyright to 2023

### 6.1.1 TestFlight build 6114 - 5 Feb 2023

Remove Twitter integration. Include alert that Twitter integration was removed.

### 6.1.1 TestFlight build 6113 - 22 Jan 2023

Fix a crashing bug when fetching data for the widget

### 6.1.1 TestFlight build 6112 - 16 Jan 2023

Add some feeds back to defaults — now an even 10 feeds

### 6.1.1 TestFlight build 6111 - 8 Jan 2023 (didn’t actually go out via TestFlight)

Fixed a crashing bug in the Feeds screen
Cut way down on number of default feeds, added BBC World News

## 6.1 Release build 6110 - 9 Nov 2022

Changes since 6.0.1…

Article themes. Several themes ship with the app, and you can create your own. You can change the theme in Preferences.
Fixed a bug that could prevent BazQux syncing when an article may not contain all the info we expect
Fixed a bug that could prevent Feedly syncing when marking a large number of articles as read
Disallow creation of iCloud account in the app if iCloud and iCloud Drive aren’t both enabled
Added links to iCloud Syncing Limitations & Solutions on iCloud Account Management UI
Copy URLs using repaired, rather than raw, feed links
Fixed bug showing quote tweets that only included an image
Video autoplay is now disallowed
Article view now supports RTL layout
Fixed a few crashing bugs
Fixed a layout bug that could happen on returning to the Feeds list
Fixed a bug where go-to-feed might not properly expand disclosure triangles
Prevented the Delete option from showing in the Edit menu on the Article View
Fixed Widget article icon lookup bug


### 6.1 TestFlight build 6109 - 31 Oct 2022

Enhanced Widget integration to make counts more accurate
Enhanced Widget integration to make make it more efficient and save on battery life

### 6.1 TestFlight build 6108 - 28 Oct 2022

Fixed a bug that could prevent BazQux syncing when an article may not contain all the info we expect
Fixed a bug that could prevent Feedly syncing when marking a large number of articles as read
Prevent Widget integration from running while in the background to remove some crashes

### 6.1 TestFlight build 6107 - 28 Sept 2022

Added links to iCloud Syncing Limitations & Solutions on iCloud Account Management UI
Prevented the Delete option from showing in the Edit menu on the Article View
Greatly reduced the possibility of a background crash caused by Widget integration
Fixed Widget article icon lookup bug

### 6.1 TestFlight build 6106 - 9 July 2022

Fix a bug where images wouldn’t appear in the widget

### 6.1 TestFlight build 6105 - 6 July 2022

Write widget icons to the shared container
Make crashes slightly less likely when building up widget data

### 6.1 TestFlight build 6104 - 6 April 2022

Building on a new machine and making sure all’s well
Moved built-in themes to the app bundle so they’re always up to date
Fixed a crash in the Feeds list related to updating the feed image
Fixed a layout bug that could happen on returning to the Feeds list
Fixed a bug where go-to-feed might not properly expand disclosure triangles

### 6.1 TestFlight build 6103 - 25 Jan 2022

Fixed regression with keyboard shortcuts.
Fixed crashing bug adding an account.

### 6.1 TestFlight build 6102 - 23 Jan 2022

Article themes. Several themes ship with the app, and you can create your own. You can change the theme in Preferences.
Copy URLs using repaired, rather than raw, feed links.
Disallow creation of iCloud account in the app if iCloud and iCloud Drive aren’t both enabled.
Fixed bug showing quote tweets that only included an image.
Video autoplay is now disallowed.
Article view now supports RTL layout.### 6.0.1 TestFlight build 608 - 28 Aug 2021

Fixed our top crashing bug — it could happen when updating a table view

### 6.0.1 TestFlight build 607 - 21 Aug 2021

Fixed bug where BazQux-synced feeds might stop updating
Fixed bug where words prepended with $ wouldn’t appear in Twitter feeds
Fixed bug where newlines would be just a space in Twitter feeds
Fixed a crashing bug in Twitter rendering
Fixed bug where hitting b key to open in browser wouldn’t always work
Fixed a crashing bug due to running code off the main thread that needed to be on the main thread
Fixed bug where article unread indicator could have wrong alpha in specific circumstances
Fixed bug using right arrow key to move focus to Article view
Fixed bug where long press could trigger a crash
Fixed bug where external URLs in Feedbin feeds might be lost
Fixed bug where favicons wouldn’t be found when a home page URL has non-ASCII characters
Fixed bug where iCloud syncing could stop prematurely when the sync database has records not in the local database
Fixed bug where creating a new folder in iCloud and moving feeds to it wouldn’t sync correctly


### 6.0 TestFlight build 604 - 31 May 2021

This is a final candidate
Updated about NetNewsWire section
Fixed bug where Tweetbot share sheet could be empty
Feedly: fixed bug where your custom name could get lost after moving a feed to a different folder
Twitter: fixed bug handling tweets containing characters made up of multiple scalars
iCloud: added explanation about when sync may be slow

### 6.0 TestFlight build 603 - 16 May 2021

Feedly: handle Feedly API change with return value on deleting a folder
NewsBlur: sync no longer includes items marked as hidden on NewsBlur
FreshRSS: form for adding account now suggests endpoint URL
FreshRSS: improved the error message for when the API URL can’t be found
iCloud: retain existing feeds moved to a folder that doesn’t exist yet (sync ordering issue)
Renamed a Delete Account button to Remove Account
iCloud: skip displaying an error message on deleting a feed that doesn’t exist in iCloud
Preferences: Tweaked text explaining Feed Providers
Feeds list: context menu for smart feeds is back (regression fix)
Feeds list: all smart feeds remain visible despite Hide Read Feeds setting
Article view: fixed zoom issue on iPad on rotation
Article view: fixed bug where mark-read button on toolbar would flash on navigating to an unread article
Article view: made footnote detection more robust
Fixed regression on iPad where timeline and article wouldn’t update after the selected feed was deleted
Sharing: handle feeds where the URL has unencoded space characters (why a feed would do that is beyond our ken)

### 6.0 TestFlight build 602 - 21 April 2021

Inoreader: don’t call it so often, so we don’t go over the API limits
Feedly: handle a specific case where Feedly started not returning a value we expected but didn’t actually need (we were reporting it as an error to the user, but it wasn’t)

