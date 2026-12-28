# Spotlight integration

The macOS app submits explicitly opened designs to CoreSpotlight and handles
search result activities. Indexing success depends on system availability and
permissions. No Finder-wide metadata importer is shipped. Finder Quick Look
and thumbnail extensions are separate from Spotlight indexing.

Apple documents metadata importers as CFPlugIns, typically embedded in
Contents/Library/Spotlight, and warns that an importer cannot override an
existing file type. See
https://developer.apple.com/documentation/coreservices/file_metadata/mdimporter
and
https://developer.apple.com/library/archive/documentation/Carbon/Conceptual/MDImporters/Concepts/Importers.html
The app uses a
named protected Core Spotlight index following
https://developer.apple.com/documentation/corespotlight/adding-your-app-s-content-to-spotlight-indexes
