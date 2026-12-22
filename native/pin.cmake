# The executable pins the exact plugin binaries, not a replaceable sidecar.
set(content "#pragma once\n")
foreach(module center left dialogue pickup)
  file(SHA256 "${${module}}" hash)
  string(APPEND content "inline constexpr char ${module}_digest[] = \"${hash}\";\n")
endforeach()
file(WRITE "${output}" "${content}")
