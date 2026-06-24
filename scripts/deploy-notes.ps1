# Reference deployment commands for ACE 12 Integration Node.
# Adjust ACE_HOME and NODE_NAME to match your installation.

$ACE_HOME = "C:\Program Files\IBM\ACE\12.0.12.27"
$NODE_NAME = "NODE1"
$PROJECT_ROOT = "C:\Users\TERMINATOR3\kafka-local"

Write-Host @"
ACE Deployment Reference
========================

1) Build BAR files in ACE Toolkit (right-click each Application -> Build BAR file)

2) Deploy BAR files (run from ACE command prompt or PowerShell):

   & "$ACE_HOME\tools\run\mqsideploy.exe" $NODE_NAME -a ProductIntegrationApp.bar
   & "$ACE_HOME\tools\run\mqsideploy.exe" $NODE_NAME -a LegacySimulatorApp.bar
   & "$ACE_HOME\tools\run\mqsideploy.exe" $NODE_NAME -a ProductEventConsumerApp.bar

3) Verify deployed flows:

   & "$ACE_HOME\tools\run\mqsireportproperties.exe" $NODE_NAME -e ProductIntegrationApp -o ComIbmMessageFlow -a

4) Optional: enable user trace for ProductRequestFlow

   & "$ACE_HOME\tools\run\mqsichangetrace.exe" $NODE_NAME -e ProductIntegrationApp -f ProductRequestFlow -t -l debug

5) Test API after deploy:

   & "$PROJECT_ROOT\scripts\test-all-scenarios.ps1"

6) Check consumer evidence log:

   Get-Content "$PROJECT_ROOT\logs\processed_events.log" -Tail 20

"@
