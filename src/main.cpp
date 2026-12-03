// Custom Includes
#include "Architecture/Game.hpp"
#include "textures.hpp"
#include "audio.hpp"

// SFML
#include <SFML/Graphics.hpp>
#include <SFML/Window.hpp>

// Standard Libraries
#include <iostream>
#include <vector>
#include <ctime>
#include <cstdlib>
#include <filesystem>

// Apple Stuff for MacOS App Bundle
#include <system_error>

#ifdef __APPLE__
#include <CoreFoundation/CoreFoundation.h>
#endif


#ifdef __APPLE__
bool setResourceDirectory()
{
    // First, try the Resources directory provided by macOS.
    CFBundleRef bundle = CFBundleGetMainBundle();

    if (bundle)
    {
        CFURLRef resourcesURL =
            CFBundleCopyResourcesDirectoryURL(bundle);

        if (resourcesURL)
        {
            CFStringRef resourcePath =
                CFURLCopyFileSystemPath(resourcesURL, kCFURLPOSIXPathStyle);

            char path[4096];

            if (resourcePath &&
                CFStringGetCString(resourcePath, path, sizeof(path),
                                   kCFStringEncodingUTF8))
            {
                std::filesystem::path resourceDir(path);

                if (std::filesystem::exists(resourceDir / "textures") &&
                    std::filesystem::exists(resourceDir / "audio"))
                {
                    std::filesystem::current_path(resourceDir);
                    CFRelease(resourcePath);
                    CFRelease(resourcesURL);
                    return true;
                }
            }

            if (resourcePath)
                CFRelease(resourcePath);

            CFRelease(resourcesURL);
        }
    }

    // Fallback: locate Resources relative to the executable.
    std::error_code error;
    auto executablePath = std::filesystem::canonical(
        "/proc/self/exe", error);

    // macOS does not provide /proc/self/exe, so use the bundle URL instead.
    if (bundle)
    {
        CFURLRef executableURL = CFBundleCopyExecutableURL(bundle);

        if (executableURL)
        {
            CFStringRef executableString =
                CFURLCopyFileSystemPath(executableURL, kCFURLPOSIXPathStyle);

            char executableBuffer[4096];

            if (executableString &&
                CFStringGetCString(executableString, executableBuffer,
                                   sizeof(executableBuffer),
                                   kCFStringEncodingUTF8))
            {
                auto resourceDir =
                    std::filesystem::path(executableBuffer)
                    .parent_path()
                    .parent_path() / "Resources";

                if (std::filesystem::exists(resourceDir / "textures") &&
                    std::filesystem::exists(resourceDir / "audio"))
                {
                    std::filesystem::current_path(resourceDir);
                    CFRelease(executableString);
                    CFRelease(executableURL);
                    return true;
                }
            }

            if (executableString)
                CFRelease(executableString);

            CFRelease(executableURL);
        }
    }

    // Development fallback.
    auto current = std::filesystem::current_path();

    if (std::filesystem::exists(current / "textures") &&
        std::filesystem::exists(current / "audio"))
        return true;

    std::cerr << "Could not locate game resources.\n";
    std::cerr << "Current directory: " << current << '\n';

    return false;
}
#endif

int main() // main function, where the flow of the game starts
{
    #ifdef __APPLE__
    if (!setResourceDirectory())
        std::cerr << "Warning: Could not locate app resources.\n";
    #endif

    std::srand(static_cast<unsigned>(std::time(nullptr))); // seed random number generator

    loadTextures(); // load game textures
    loadAudio(); // load game audio

    sf::RenderWindow window(sf::VideoMode({SCREEN_WIDTH, SCREEN_HEIGHT}), "Croupier Demo", sf::Style::Default); // declare window
    window.setFramerateLimit(60); // set fps limit to avoid too much GPU stress

    Game game(window); // declare Game object, which manages the overall game flow and StateManager
    game.run(); // run the game, which starts the game loop inside Game class

    return 0; // return 0 to finish the main function when the game is quit
}