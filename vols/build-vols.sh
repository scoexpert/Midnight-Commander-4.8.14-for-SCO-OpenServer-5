#!/bin/sh
#
# build-vols.sh - build the Scoexpert:MC VOLs package.
#
# Run on the SCO build server, where CDMT lives. Needs mkvol.sh from
# sco-vols/bin at $MKVOL.
#
# This package needs its own build of mc, not the tarball one:
#
#   PREFIX=/opt/K/Scoexpert/MC/4.8.14 ./build.sh
#
# mc has its data paths compiled in, and for the package the right prefix is
# the component directory itself, so share/mc, etc/mc and libexec/mc are found
# exactly where custom puts them. Only the four programs and the manual pages
# are then exported to /usr/local, which is on the stock PATH.
#
# This is the opposite choice from screen-sco and postgresql-sco, which keep a
# /usr/local prefix and export the whole tree. Either works. mc is the case
# where exporting everything would mean a symlink for each of 187 files,
# including 42 extfs helpers, so building for the component path is cheaper.
#
# A rebuild is therefore mandatory when the vendor changes: the vendor name is
# part of the compiled-in path, and a package repacked under a new vendor from
# an old binary starts cleanly and then silently has no syntax highlighting, no
# extension bindings and no extfs helpers.

set -e

VERSION=4.8.14
CODE=MC
VENDOR=Scoexpert
DESC="Scoexpert mc, GNU Midnight Commander"

TREE=${TREE:-/u1/mcrebuild/install}
OUT=${OUT:-/u1/vols/$CODE}
MKVOL=${MKVOL:-/u1/mkvol.sh}

[ -d "$TREE" ] || { echo "build-vols.sh: $TREE is not a directory" >&2; exit 2; }
[ -f "$MKVOL" ] || { echo "build-vols.sh: $MKVOL is missing" >&2; exit 2; }

# Refuse a tree built for the wrong prefix, which is the one mistake that
# produces a package that looks right and is not.
if strings "$TREE/bin/mc" 2>/dev/null | grep -q "/opt/K/$VENDOR/$CODE/$VERSION"
then
	:
else
	echo "build-vols.sh: $TREE/bin/mc was not built for" >&2
	echo "  /opt/K/$VENDOR/$CODE/$VERSION. Rebuild with:" >&2
	echo "  PREFIX=/opt/K/$VENDOR/$CODE/$VERSION ./build.sh" >&2
	exit 2
fi

# mcedit, mcview and mcdiff ship as symlinks to mc. An exported symlink
# installs correctly but custom -r leaves the export behind dangling, so they
# become real copies. mc reads argv[0] to decide which face to present, so the
# copies behave exactly as the symlinks did.
for l in mcedit mcview mcdiff
do
	if [ -h "$TREE/bin/$l" ]
	then
		rm -f "$TREE/bin/$l"
		cp "$TREE/bin/mc" "$TREE/bin/$l"
		chmod 0755 "$TREE/bin/$l"
		echo "build-vols.sh: bin/$l copied in place of a symlink"
	fi
done

rm -rf "$OUT"
mkdir -p "$OUT"

# No -p and no -e: the default export of ./bin/* plus ./share/man/man* into
# /usr/local is exactly right here, because the data files are reached through
# the compiled-in component path rather than through the export tree.
/bin/sh "$MKVOL" -c "$CODE" -V "$VERSION" -v "$VENDOR" -t "$TREE" -d "$DESC" -o "$OUT"

echo "built: $OUT/archives/TAPE"
ls -l "$OUT/archives/TAPE"/VOL.000.* 2>/dev/null | grep -v '\.files$' | grep -v '\.sum$'
