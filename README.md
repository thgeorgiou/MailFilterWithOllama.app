# MailFilterWithOllama

This is a vibe-coded extension for Apple's Mail.app that sends each received mail to an ollama instance. Based on a set of user-defined rules, mails can be classified are spam or be trashed outright.
I pretty much used Claude to write this since I am not familiar with Swift or UIKit at all, in general it seems okay, for a personal tool it passes the smell-test.

For use, download XCode, build the app, use 'Product > Archive' from the menu bar. After a bit the 'Organizer' will pop up, where you can select 'Distribute App' > 'Custom' > 'Copy' which will give you an `.app` you can use.
Then you go to Mail.app settings, Extensions and enable MailFilterWithOllama.

Make sure you define some rules in the settings (by opening MailFilterWithOllama.app)!

![A screenshot of MailFilterWithOllama](./screenshot.png)


## Does it do a good job?

In my usecase, I had a lot of spam from fake conferences and academic journals. With a related rule, gemma4 does a decent job at picking these up but will also do some nonsensical actions like drop a random invoice. I am still tuning my fitler rules but in general the infrastructure seems okay.

