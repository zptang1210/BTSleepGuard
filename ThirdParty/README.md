# Programs that come with BlueFizz

BlueFizz uses two small command line programs that others wrote. They are
separate programs, built from their authors' unchanged source code, which is in
this folder.

| | blueutil | sleepwatcher |
|---|---|---|
| What it does here | turns Bluetooth on and off | notices when the Mac sleeps and wakes up |
| Version | 2.14.0 | 2.2.1 |
| Copyright | Frederik Seiffert, Ivan Kuchin | Bernhard Baehr |
| License | MIT, see [LICENSE.txt](blueutil/LICENSE.txt) | GPL version 3 or later, see [COPYING.txt](sleepwatcher/COPYING.txt) |
| Source code | `blueutil/blueutil-2.14.0.tar.gz` | `sleepwatcher/sleepwatcher_2.2.1.tgz` |
| Website | https://github.com/toy/blueutil | https://www.bernhard-baehr.de |

`build.sh` in this folder builds both from the source code.

BlueFizz runs copies of them. The copy of sleepwatcher is called BlueFizz Helper,
because macOS shows that name when it asks about permissions.
