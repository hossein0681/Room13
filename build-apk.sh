#!/bin/sh
npm install
npx cordova platform add android
npx cordova build android --release
