# File formats

DST uses 512-byte headers and three-byte balanced-ternary movements. Sequin
commands are reported as unsupported. DST colors are synthetic unless separately
provided. PES versions 1, 2, 2.2, 3, 4, 5, 5.5, 5.6, 6, 7, 8, 9 and 10 are
recognized by signature and decoded from their embedded PEC stitch block.
PES v5–10 thread headers are read for simple designs with no programmable fills,
motifs or feather patterns. Ambiguous mappings fall back to the PEC chart. JEF uses a little-endian stitch
offset and palette indices at byte 116. Unknown controls produce warnings.
Trims inferred by machines from sequences of jumps are not counted as explicit
trims. Chart colors are approximations and do not establish physical thread.
The included PES fixtures use v1. The DST and JEF fixtures are generated independently.
Other PES versions and custom thread mappings require additional fixtures.

References include the readers and chart data from
[pyembroidery](https://github.com/EmbroidePy/pyembroidery). The binary layouts were checked
against its readers. Chart values are factual format palette mappings.

The pyembroidery project is MIT licensed. Its license is included in
Licenses/pyembroidery.txt. The Swift palette tables use its published chart
values. The decoder was independently implemented in Swift using the reader
layouts as a reference. The original geometric and floral fixtures were
created by the repository's generator scripts with pyembroidery 1.5.1.
