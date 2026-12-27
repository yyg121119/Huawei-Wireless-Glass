
#!/usr/bin/env bash
set -euo pipefail

# Huawei Wireless Glass
# One-file Android project generator

mkdir -p .github/workflows
mkdir -p app/src/main/java/com/huawei/wirelessglass
mkdir -p app/src/main/res/xml
mkdir -p app/src/main/res/values

cat > settings.gradle.kts <<'EOF'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS) {
    }
}
rootProject.name = "HuaweiWirelessGlass"
include(":app")
EOF

# Correct repository configuration
cat > settings.gradle.kts <<'EOF'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "HuaweiWirelessGlass"
include(":app")
EOF

cat > build.gradle.kts <<'EOF'
plugins {
    id("com.android.application") version "8.7.3" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
}
EOF

cat > gradle.properties <<'EOF'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
kotlin.code.style=official
EOF

cat > app/build.gradle.kts <<'EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.huawei.wirelessglass"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.huawei.wirelessglass"
        minSdk = 26
        targetSdk = 32
        versionCode = 1
        versionName = "1.0"
    }
}
EOF

cat > app/src/main/res/values/strings.xml <<'EOF'
<resources>
    <string name="app_name">Wireless Glass</string>
    <string name="accessibility_description">
        Wireless Glass 辅助服务，仅用于辅助操作界面
    </string>
</resources>
EOF

cat > app/src/main/res/xml/accessibility_service_config.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<accessibility-service
    xmlns:android="http://schemas.android.com/apk/res/android"
    android:accessibilityEventTypes="typeWindowStateChanged"
    android:accessibilityFeedbackType="feedbackGeneric"
    android:notificationTimeout="100"
    android:canRetrieveWindowContent="false"
    android:description="@string/accessibility_description"/>
EOF

cat > app/src/main/AndroidManifest.xml <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:theme="@android:style/Theme.Material.Light.NoActionBar"
        android:label="@string/app_name"
        android:allowBackup="false">

        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>

        <service
            android:name=".GlassAccessibilityService"
            android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE"
            android:exported="false">
            <intent-filter>
                <action android:name="android.accessibilityservice.AccessibilityService"/>
            </intent-filter>
            <meta-data
                android:name="android.accessibilityservice"
                android:resource="@xml/accessibility_service_config"/>
        </service>

    </application>
</manifest>
EOF

cat > app/src/main/java/com/huawei/wirelessglass/GlassAccessibilityService.kt <<'EOF'
package com.huawei.wirelessglass

import android.accessibilityservice.AccessibilityService
import android.view.accessibility.AccessibilityEvent

class GlassAccessibilityService : AccessibilityService() {
    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // 不读取密码、输入内容或其他敏感信息
    }

    override fun onInterrupt() {}
}
EOF

cat > app/src/main/java/com/huawei/wirelessglass/MainActivity.kt <<'EOF'
package com.huawei.wirelessglass

import android.app.Activity
import android.os.Bundle
import android.os.Build
import android.content.Intent
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.provider.Settings
import android.graphics.Color
import android.graphics.Typeface
import android.view.Gravity
import android.widget.*

class MainActivity : Activity() {

    private lateinit var report: TextView

    private fun button(
        parent: LinearLayout,
        label: String,
        action: () -> Unit
    ) {
        parent.addView(Button(this).apply {
            text = label
            setOnClickListener { action() }
        })
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(24, 35, 24, 24)
            setBackgroundColor(Color.rgb(230, 240, 255))
        }

        root.addView(TextView(this).apply {
            text = "Wireless Glass"
            textSize = 30f
            gravity = Gravity.CENTER
            typeface = Typeface.DEFAULT_BOLD
            setTextColor(Color.rgb(35, 85, 155))
        })

        root.addView(TextView(this).apply {
            text = "HUAWEI · LIQUID GLASS"
            textSize = 12f
            gravity = Gravity.CENTER
            setTextColor(Color.GRAY)
        })

        report = TextView(this).apply {
            textSize = 15f
            setTextColor(Color.DKGRAY)
            setPadding(12, 25, 12, 25)
        }
        root.addView(report)

        button(root, "刷新 ADB 状态") {
            refresh()
        }

        button(root, "申请无障碍授权") {
            startActivity(
                Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)
            )
        }

        button(root, "打开开发者选项") {
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
            )
        }

        button(root, "检查 Shizuku") {
            val installed = try {
                packageManager.getPackageInfo(
                    "moe.shizuku.privileged.api", 0
                )
                true
            } catch (_: Exception) {
                false
            }

            Toast.makeText(
                this,
                if (installed) "已安装 Shizuku" else "未检测到 Shizuku",
                Toast.LENGTH_LONG
            ).show()
        }

        button(root, "复制检测报告") {
            val clipboard = getSystemService(
                Context.CLIPBOARD_SERVICE
            ) as ClipboardManager

            clipboard.setPrimaryClip(
                ClipData.newPlainText("Wireless Glass", report.text)
            )
            Toast.makeText(
                this, "已复制", Toast.LENGTH_SHORT
            ).show()
        }

        setContentView(ScrollView(this).apply {
            addView(root)
        })

        refresh()
    }

    private fun refresh() {
        report.text = """
            DEVICE INFORMATION

            Manufacturer: ${Build.MANUFACTURER}
            Model: ${Build.MODEL}
            Android: ${Build.VERSION.RELEASE}
            Kernel: ${System.getProperty("os.version")}
            ABI: ${Build.SUPPORTED_ABIS.joinToString()}
            Security Patch: ${Build.VERSION.SECURITY_PATCH}

            ADB STATUS

            TCP 5555: Cannot verify
            Wireless ADB: Not verified
            System authorization: Required

            CVE-2026-43284:
            Patch status unknown

            ROOT: Not required
            BOOTLOADER UNLOCK: Not required
        """.trimIndent()
    }
}
EOF

cat > .github/workflows/build.yml <<'EOF'
name: Build Huawei Wireless Glass

on:
  workflow_dispatch:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Setup Android SDK
        uses: android-actions/setup-android@v3

      - name: Setup Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: '8.9'

      - name: Generate Android project
        run: bash setup.sh --generate-only
        if: false

      - name: Build APK
        run: gradle assembleDebug

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: Huawei-Wireless-Glass-APK
          path: app/build/outputs/apk/debug/*.apk
          if-no-files-found: error
EOF

echo "Huawei Wireless Glass project generated."
echo "Run: gradle assembleDebug"
