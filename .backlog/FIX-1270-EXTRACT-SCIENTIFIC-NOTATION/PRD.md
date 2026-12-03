# FIX-1270-EXTRACT-SCIENTIFIC-NOTATION — `mission extract` refuses `3E-05`

Status: 🔄 in-progress

Issue #1270: a mission written by a third-party tool carries numbers in scientific notation with an uppercase exponent, such as `3E-05`. Lua and DCS accept it; `veaf-tools mission extract` stops with `Unserialize luadata failed ... unexpected character`. DCS and our own writer emit lowercase, so the case is rare, but the reader should take what Lua takes.

David chose to accept any casing in the reader (option 1), rather than ask the third-party tool to write lowercase. The bundled `luadata` reader only looked for `e` in its number states; it now also looks for `E`, for integers (`2E5`) and fractions (`1.5E+10`) alike, in values and in keys.

One ticket.
