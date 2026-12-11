Name:       harbour-captains-bible
Summary:    Captain's Bible
Version:    0.5
Release:    1
License:    LICENSE
URL:        http://example.org/
Source0:    %{name}-%{version}.tar.bz2

Requires:   sailfishsilica-qt5 >= 0.10.9

BuildRequires:  pkgconfig(sailfishapp) >= 1.0.2
BuildRequires:  pkgconfig(Qt5Core)
BuildRequires:  pkgconfig(Qt5Qml)
BuildRequires:  pkgconfig(Qt5Quick)
BuildRequires:  desktop-file-utils
BuildRequires:  pkgconfig(Qt5Concurrent)

%description
Bible study app that allows download and use of modules for different versions of the Bible, commentaries, dictionaries, graphics and books from the Sword project (http://crosswire.org/sword/index.jsp). The app or its developer are not affiliated with the Sword project.

%prep
%setup -q -n %{name}-%{version}

%build
%qmake5
%make_build

%install
%qmake5_install

desktop-file-install --delete-original \
  --dir %{buildroot}%{_datadir}/applications \
  %{buildroot}%{_datadir}/applications/*.desktop

%files
%defattr(-,root,root,-)
%{_bindir}/%{name}
%{_datadir}/%{name}
%{_datadir}/applications/%{name}.desktop
%{_datadir}/icons/hicolor/*/apps/%{name}.png

%changelog
* Fri Dec 11 2026 Martin Book <martin@fambook.nu> 0.5-1
- Redesigned footnote display for a cleaner reading experience.
- Hide footnote markers until a verse is tapped.
- Indicate verses containing footnotes with a subtle, theme-aware frame.
- Preserve original footnote markers in Bible text and footnotes.
- Improve handling of embedded footnotes.
- Add compatibility with commentary databases without a marker column.

* Tue Dec 08 2026 Martin Book <martin@fambook.nu> 0.4-9
- Centered selected Bible verses within the reading viewport
- Improved verse visibility on devices with in-display cameras

* Mon Dec 07 2026 Martin Book <martin@fambook.nu> 0.4-8
- Redesigned cover layout for improved readability
- Added adaptive font sizing based on verse length
- Centered Bible references and verse text
- Reserved space for cover navigation buttons
- Fixed inconsistent Bible book identifiers in Verse of the Day
- Fixed navigation from cover to daily Bible verses
- Improved daily verse date calculations and leap year handling

* Thu Nov 12 2026 Martin Book <martin@fambook.nu> 0.4-7
- Re-introduced dynamic Cover Page content modes (Verse of the Day, Bookmarks, Ribbons, and Combined)
- Added direct passage activation from Cover Page play button via Nemo.Configuration synchronization
- Added automatic verse scrolling when selecting a verse from SelectPage or opening from the Cover Page
- Simplified ApplicationWindow architecture and removed redundant signal bridges

* Wed Nov 11 2026 Martin Book <martin@fambook.nu> 0.4-6
- Reverted QML navigation to stable baseline
- Fixed chapter text rendering issue on passage selection
- Restored reliable 3-slot circular buffer
- Maintained 0-8 dynamic reading ribbons

* Tue Nov 10 2026 Martin Book <martin@fambook.nu> 0.4-5
- Added direct chapter navigation from Cover Page
- Improved ribbon active state visual indication

* Tue Oct 27 2026 Martin Book <martin@fambook.nu> 0.4-4
- Feature 3: Added header Ribbon Bookmarks with custom outline icons
- Added left-aligned positioning, haptic feedback, and visual flash placement indicators
- Improved spacing and instant chapter navigation from headers

* Mon Oct 26 2026 Martin Book <martin@fambook.nu> 0.4-3
- Performance improvement for copy verse and create note from multiple verses

* Sun Oct 25 2026 Martin Book <martin@fambook.nu> 0.4-2
- Add folder accordion layout for Study Notes page
- Implement multi-verse selection and clipboard copying mechanism
- Fix top bar rendering using high-z overlay for full screen view

* Sat Oct 24 2026 Martin Book <martin@fambook.nu> 0.4-1
- Added custom SQLite study notes system with topic auto-completion
- Integrated inline verse notes editor with passage previews
- Added customizable single-verse clipboard copying (headers/footers, delimiters, verse numbers)
- Added display blanking prevention setting for scripture reading

* Thu Oct 22 2026 Martin Book <martin@fambook.nu> 0.3-3
- Embedded Scripture verse excerpts inside full chapter commentary view
- Fixed active Bible module resolving from dconf settings

* Wed Oct 21 2026 Martin Book <martin@fambook.nu> - 0.3-2
- Bug fix for verse commentaries that previously were not shown
- App remembers last read commentary

* Tue Oct 20 2026 Martin Book <martin@fambook.nu> - 0.3-1
- Added working Strong's concordance integration with tap-to-open links
- Implemented global multi-dictionary search and automatic module selection
- Fixed QML delegate scoping and property resolution bugs
- Verse commentary implemented by long press

* Mon Oct 19 2026 Martin Book <martin@fambook.nu> 0.2-7
- Made a filter to make sure only Bibles are in the list of Select Bible translation

* Sun Oct 18 2026 Martin Book <martin@fambook.nu> 0.2-6
- Commentary view updated with verse numbers
- Module selection in commentary view shows if the commentary has comments on selected chapter
- Search function added with ability to search current or other Bible modules and different parts of Holy Scripture

* Sat Oct 17 2026 Martin Book <martin@fambook.nu> 0.2-5
- Fixes to Bible Maps, still only Swedish and English are stable
- Map zoom works in the Swedish module, best way for larger image in other modules is landscape mode

* Sat Oct 17 2026 Martin Book <martin@fambook.nu> 0.2-4
- Fixed image scaling issue in MapPage.qml by injecting dynamic width attributes

* Sat Oct 17 2026 Martin Book <martin@fambook.nu> 0.2-3
- Fixed VOTD book mapping for Ephesians (Efes) and Romans on Cover page
- Started work on Bible Maps but it is not yet fully functional
- Fixed verse text rendering line breaks for MyBible modules
- Updated SearchField to filter on EnterKey in ModuleDownloaderPage

* Fri Oct 16 2026 Martin Book <martin@fambook.nu> 0.2-1
- Added language dividers with custom boxes in ModuleSelectPage
- Shortened book names in Verse of the Day to short format (e.g., "1 Kor")
- Expanded verse text budget on CoverPage to fit up to 9 lines
- Optimized circular chapter buffer for smooth 60fps swipes
- Updated RPM versioning for OpenRepos release

* Thu Oct 15 2026 Martin Book <martin@fambook.nu> 0.1-4
- Preserved original inline note markers in verse text
- Initial cover action and circular buffer foundation
