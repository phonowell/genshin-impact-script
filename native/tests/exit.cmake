cmake_minimum_required(VERSION 3.28)
execute_process(COMMAND ${emulator} "${gis}" ${args}
                RESULT_VARIABLE status TIMEOUT 15
                OUTPUT_VARIABLE actual OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT status STREQUAL expected OR NOT actual STREQUAL output)
  message(FATAL_ERROR "gis ${args}: expected ${expected} '${output}', got ${status} '${actual}'")
endif()
