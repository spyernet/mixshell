# SPDX-License-Identifier: Apache-2.0
# Copyright (c) 2026 Mizen. Clean-room Material Design 3 colour utilities.
cmake_minimum_required(VERSION 3.22)
project(mizen-m3colours VERSION 1.0.0 LANGUAGES CXX)

add_library(m3colours INTERFACE)
add_library(m3colours::m3colours ALIAS m3colours)

target_include_directories(m3colours INTERFACE
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:include>
)
target_compile_features(m3colours INTERFACE cxx_std_20)
