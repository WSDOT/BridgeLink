Support {#support}
=======
There are a variety of support options for BridgeLink and its applications.

## Support from WSDOT
WSDOT engineers are working for the tax payers of the State of Washington. In general, WSDOT only provides support to WSDOT engineers. WSDOT is not obligated to provide support to anyone else.

Engineers employed by local agencies in Washington State and consulting engineers that are working on projects directly for WSDOT or local agencies in Washington State can also get support from WSDOT. However this is done on an "as available" basis. That is, WSDOT staff will provide basic support if they have time and it does not significantly detract from performing regular duties.

WSDOT will support others on a case by case basis when doing so is mutually beneficial. Consider the following examples:

> You think there is an error in the software. WSDOT wants to know about all possible errors so they can be addressed. WSDOT will work with you to resolve the issue. This is mutually beneficial.

> You are confused about how the software performs a particular function or how to model a complex structure. The software documentation isn't helping you resolve the issue. WSDOT wants the software to be as easy to use as possible. You are helping WSDOT understand shortcomings in the software and WSDOT is helping you use the software. This can be mutually beneficial in certain situations.

> You are not experienced with the engineering principles or design requirements being employed by the software and need support understanding the bridge design specifications, bridge design manuals, inputs to the software and analysis results. This is not mutually beneficial and WSDOT will not provide support.

You will be referred to the support options described below when WSDOT cannot provide support.

## Log Files and Reporting a Problem
BridgeLink writes a log file every time it runs. The log records what the program did and the details of any errors. When you report a problem, the log helps whoever is helping you find out what went wrong.

* **Where the logs are:** in the `Logs` folder in BridgeLink's application data folder, `%APPDATA%\BridgeLink\Logs`. Select *Help > Open Log Folder* to open it. Each run has its own log, named with the date, the time and a process number, for example `BridgeLink_20261216_093000_1234.log`, so two copies of BridgeLink running at once never share a log. The 10 most recent logs are kept; older ones are deleted when BridgeLink starts.
* **Command line runs** (see @ref command_line_options) write their logs to `Logs\CommandLine` instead, and the 1,000 most recent are kept, so batch runs never push out the logs of your interactive sessions.
* **How much detail:** select *Help > Logs* and choose *Minimal* (the normal setting) or *Verbose*. The choice lasts until BridgeLink closes. To log verbosely from the start, run BridgeLink with the /v option.
* **Diagnostic files:** when an internal error occurs, the error message gives the full path of the log and, when one was saved, of a *diagnostic file* (`.dmp`) in the same folder. A diagnostic file records the state of the program at the moment of the error. The three most recent are kept. Nothing is sent anywhere automatically.

When you report a problem, please include your project file, the log file, and the diagnostic file if there is one.

## Peer-to-Peer Support
[BridgeSight Inc.](http://www.bridgesight.com) is generously hosting peer-to-peer support forums at [PGSuper.com](http://www.pgsuper.com). There is no cost to use these forums, though a user account is required. Questions are posted to these public forums and users of the software provide answers. Engineers from WSDOT and BridgeSight monitor these forums and occasionally answer general questions.
 
> WSDOT and BridgeSight are not obligated to provide support in these forums. These support forums are provided as a courtesy from BridgeSight Inc.

**The success of the peer-to-peer forums relies on participation from users like you.**

## Professional Support
Professional support can be purchased from third party vendors. The extent of the support services are between you and the service provider. Support options typically include annual support agreements and per-incident support services.

Known third party support vendors are:
* BridgeSight Inc.<br>
    http://www.bridgesight.com <br>
    877-441-0346

> Please let WSDOT know about other third party support vendors
