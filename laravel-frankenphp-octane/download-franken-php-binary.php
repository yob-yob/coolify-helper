<?php

function downloadFrankenPhpBinary()
{
    $arch = php_uname('m');
    $os = PHP_OS_FAMILY;

    // Map OS + arch to FrankenPHP asset name
    if ($os === 'Linux' && $arch === 'x86_64') {
        $assetName = 'frankenphp-linux-x86_64';
    } elseif ($os === 'Linux' && $arch === 'aarch64') {
        $assetName = 'frankenphp-linux-aarch64';
    } elseif ($os === 'Darwin') {
        $assetName = "frankenphp-mac-$arch";
    } else {
        throw new RuntimeException(
            'FrankenPHP binaries are only available for Linux (x86_64, aarch64) and macOS. ' .
            'Other systems should use Docker images or compile FrankenPHP manually.'
        );
    }

    // Fetch latest release info from GitHub
    $opts = [
        "http" => [
            "header" => "Accept: application/vnd.github+json\r\n" .
                        "X-GitHub-Api-Version: 2022-11-28\r\n" .
                        "User-Agent: PHP\r\n"
        ]
    ];
    $context = stream_context_create($opts);
    $json = file_get_contents("https://api.github.com/repos/dunglas/frankenphp/releases/latest", false, $context);

    if ($json === false) {
        throw new RuntimeException("Failed to fetch release info from GitHub.");
    }

    $release = json_decode($json, true);
    $assets = $release['assets'] ?? [];

    foreach ($assets as $asset) {
        if ($asset['name'] !== $assetName) {
            continue;
        }

        echo "Downloading FrankenPHP binary: " . $asset['name'] . PHP_EOL;

        $url = $asset['browser_download_url'];
        $path = __DIR__ . '/frankenphp';

        // Download with cURL (progress shown in CLI)
        $fp = fopen($path, 'w+');
        if (!$fp) {
            throw new RuntimeException("Cannot write to $path");
        }

        $ch = curl_init($url);
        curl_setopt($ch, CURLOPT_FILE, $fp);
        curl_setopt($ch, CURLOPT_FOLLOWLOCATION, true);
        curl_setopt($ch, CURLOPT_NOPROGRESS, false);
        curl_setopt($ch, CURLOPT_PROGRESSFUNCTION, function ($resource, $download_size, $downloaded, $upload_size, $uploaded) {
            if ($download_size > 0) {
                $percent = round(($downloaded / $download_size) * 100, 2);
                echo "\rDownloading: $percent%";
            }
        });

        $success = curl_exec($ch);
        curl_close($ch);
        fclose($fp);

        echo PHP_EOL;

        if (!$success) {
            throw new RuntimeException("Failed to download FrankenPHP binary.");
        }

        chmod($path, 0755);

        return $path;
    }

    throw new RuntimeException("FrankenPHP asset '$assetName' not found in the latest release.");
}

// Example usage:
try {
    $binaryPath = downloadFrankenPhpBinary();
    echo "FrankenPHP downloaded to: $binaryPath\n";
} catch (RuntimeException $e) {
    echo "Error: " . $e->getMessage() . "\n";
}
