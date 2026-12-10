cmake_minimum_required(VERSION 3.16)
project(two_player_game LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_library(game_core
    src/game.cpp
)
target_include_directories(game_core PUBLIC include)
target_compile_options(game_core PRIVATE -Wall -Wextra -Wpedantic)

add_executable(two_player_game src/main.cpp)
target_link_libraries(two_player_game PRIVATE game_core)
target_compile_options(two_player_game PRIVATE -Wall -Wextra -Wpedantic)

enable_testing()
add_executable(game_tests tests/game_test.cpp)
target_link_libraries(game_tests PRIVATE game_core)
target_compile_options(game_tests PRIVATE -Wall -Wextra -Wpedantic)
add_test(NAME game_tests COMMAND game_tests)
