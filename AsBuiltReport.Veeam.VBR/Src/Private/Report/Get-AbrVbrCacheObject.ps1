function Get-AbrVbrCacheObject {
    #region Backup Infrastructure
    try {
        Write-PScriboMessage 'Calling VbrManagedServers Global Cmdlet'
        $script:VbrManagedServers = Get-VBRServer | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRServer Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRServerSession Global Cmdlet'
        $script:VbrSession = Get-VBRServerSession
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRServerSession Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRInstalledLicense Global Cmdlet'
        $script:VbrLicenses = Get-VBRInstalledLicense
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRInstalledLicense Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRBackupServerCertificate Global Cmdlet'
        $script:TLSSettings = Get-VBRBackupServerCertificate
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRBackupServerCertificate Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRMailNotificationConfiguration Global Cmdlet'
        $script:EmailSettings = Get-VBRMailNotificationConfiguration
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRMailNotificationConfiguration Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRSecurityOptions Global Cmdlet'
        $script:SecurityOptions = Get-VBRSecurityOptions
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRSecurityOptions Global Cmdlet: $($_.Exception.Message)"
    }

    if ($VbrVersion.Major -ge 13) {
        try {
            Write-PScriboMessage 'Calling Get-VBRHighAvailabilityCluster Global Cmdlet'
            $script:HACluster = Get-VBRHighAvailabilityCluster -WarningAction SilentlyContinue
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRHighAvailabilityCluster Global Cmdlet: $($_.Exception.Message)"
        }
    }
    #endregion

    #region Tape Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeServer Global Cmdlet'
        $script:TapeServer = Get-VBRTapeServer | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeServer Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeLibrary Global Cmdlet'
        $script:TapeLibrary = Get-VBRTapeLibrary | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeLibrary Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeMediaPool Global Cmdlet'
        $script:TapeMediaPool = Get-VBRTapeMediaPool | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeMediaPool Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeVault Global Cmdlet'
        $script:TapeVault = Get-VBRTapeVault | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeVault Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeDrive Global Cmdlet'
        $script:TapeDrive = Get-VBRTapeDrive | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeDrive Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRTapeMedium Global Cmdlet'
        $script:TapeMedium = Get-VBRTapeMedium | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeMedium Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Backup Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRWANAccelerator Global Cmdlet'
        $script:WANAccels = Get-VBRWANAccelerator | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRWANAccelerator Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Tape Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRNDMPServer Global Cmdlet'
        $script:NDMPObjs = Get-VBRNDMPServer | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRNDMPServer Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Inventory
    try {
        Write-PScriboMessage 'Calling Get-VBRProtectionGroup Global Cmdlet'
        $script:InventObjs = Get-VBRProtectionGroup | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Physical Infrastructure Summary Cmdlet Section: $($_.Exception.Message)"
    }

    $script:vCenter = $VbrManagedServers | Where-Object { $_.Type -eq 'VC' }
    $script:ESXi = $VbrManagedServers | Where-Object { $_.Type -eq 'ESXi' }
    $script:HvCluster = $VbrManagedServers | Where-Object { $_.Type -eq 'HvCluster' }
    $script:HvServer = $VbrManagedServers | Where-Object { $_.Type -eq 'HvServer' }
    try {
        Write-PScriboMessage 'Calling Get-VBRProtectionGroup Global Cmdlet'
        $script:ProtectionGroups = Get-VBRProtectionGroup | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Physical Infrastructure Inventory Summary Global Cmdlet: $($_.Exception.Message)"
    }
    if ($VbrVersion -lt [version]'12.1') {
        try {
            Write-PScriboMessage 'Calling Get-VBRNASServer Global Cmdlet'
            $script:Shares = Get-VBRNASServer -WarningAction SilentlyContinue
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRNASServer Global Cmdlet: $($_.Exception.Message)"
        }
    } else {
        try {
            Write-PScriboMessage 'Calling Get-VBRUnstructuredServer Global Cmdlet'
            $script:ShareObjs = Get-VBRUnstructuredServer
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRUnstructuredServer Global Cmdlet: $($_.Exception.Message)"
        }
        $script:FileServers = $ShareObjs | Where-Object { $_.Type -eq 'FileServer' }
        $script:NASFillers = $ShareObjs | Where-Object { $_.Type -eq 'SANSMB' }
        $script:FileShares = $ShareObjs | Where-Object { $_.Type -eq 'SMB' -or $_.Type -eq 'NFS' }
        $script:ObjectStorage = $ShareObjs | Where-Object { $_.Type -eq 'AzureBlobServer' -or $_.Type -eq 'AmazonS3Server' -or $_.Type -eq 'S3CompatibleServer' }
    }

    try {
        Write-PScriboMessage 'Calling Get-VBREntraIDTenant Global Cmdlet'
        $script:EntraIDObjs = Get-VBREntraIDTenant
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBREntraIDTenant Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Jobs
    try {
        Write-PScriboMessage 'Calling Get-VBRJob Global Cmdlet'
        $script:Bkjobs = Get-VBRJob -WarningAction SilentlyContinue | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRJob Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRBackupCopyJob Global Cmdlet'
        $script:BkCopyjobs = Get-VBRBackupCopyJob -WarningAction SilentlyContinue | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRBackupCopyJob Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRTapeJob Global Cmdlet'
        $script:TBkjobs = Get-VBRTapeJob | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeJob Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRSureBackupJob Global Cmdlet'
        $script:SBkjobs = Get-VBRSureBackupJob | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRSureBackupJob Global Cmdlet: $($_.Exception.Message)"
    }

    # try {
    #     Write-PScriboMessage 'Calling Get-VBRHvVirtualLabConfiguration Global Cmdlet'
    #     $script:SBkHvVLC = Get-VBRHvVirtualLabConfiguration
    # } catch {
    #     Write-PScriboMessage -IsWarning "SureBackup Hyper-V Virtual Lab Configuration Global Cmdlet: $($_.Exception.Message)"
    # }

    # try {
    #     Write-PScriboMessage 'Calling Get-VBRViVirtualLabConfiguration Global Cmdlet'
    #     $script:SBkViVLC = Get-VBRViVirtualLabConfiguration
    # } catch {
    #     Write-PScriboMessage -IsWarning "SureBackup vSphere Virtual Lab Configuration Global Cmdlet: $($_.Exception.Message)"
    # }

    try {
        Write-PScriboMessage 'Calling Get-VBRBackup Global Cmdlet'
        $script:BackupJobs = Get-VBRBackup | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRBackup Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRUnstructuredBackupJob Global Cmdlet'
        $script:UnstructuredBackupJobs = Get-VBRUnstructuredBackupJob | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRUnstructuredBackupJob Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRNASBackupJob Global Cmdlet'
        $script:NASBackupJobs = Get-VBRUnstructuredBackupJob | Where-Object { $_.GetType().Name -eq 'VBRNASBackupJob' }
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRNASBackupJob Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRTapeBackup Global Cmdlet'
        $script:TapeBackupJobs = Get-VBRTapeBackup -WarningAction SilentlyContinue | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRTapeBackup Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRComputerBackupJob Global Cmdlet'
        $script:ABkjobs = Get-VBRComputerBackupJob | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRComputerBackupJob Global Cmdlet: $($_.Exception.Message)"
    }

    #endregion

    #region Backup Restore Points
    try {
        Write-PScriboMessage 'Calling Get-VBRRestorePoint Global Cmdlet'
        # Query restore points per known backup. Calling Get-VBRRestorePoint without -Backup also
        # contacts connected Cloud Connect service providers and can block for a long time when a
        # provider rejects the connection (#294).
        # Backups are queried one by one because Get-VBRRestorePoint fails for backups created by
        # enterprise application plug-ins and for encrypted backups. The result is stored per backup
        # because the BackupId of a restore point in a per-machine chain is the Id of the child backup.
        $script:BackupJobRestorePoints = @{}
        foreach ($Backup in @($script:BackupJobs) + @($script:TapeBackupJobs) | Where-Object { $_ }) {
            try {
                $script:BackupJobRestorePoints["$($Backup.Id)"] = @(Get-VBRRestorePoint -Backup $Backup -ErrorAction Stop)
            } catch {
                Write-PScriboMessage "Get-VBRRestorePoint: skipping backup $($Backup.Name): $($_.Exception.Message)"
            }
        }
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRRestorePoint Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Jobs
    try {
        Write-PScriboMessage 'Calling Get-VBREntraIDTenantBackupJob Global Cmdlet'
        $script:EntraIDTenantBkjobs = Get-VBREntraIDTenantBackupJob | Sort-Object -Property 'Name'
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBREntraIDTenantBackupJob Global Cmdlet: $($_.Exception.Message)"
    }

    $script:ApplicationBkjobs = $null
    $script:ApplicationBkjobSessions = @{}
    if ($InfoLevel.Jobs.Plugin -ge 1 -and (Get-Command 'Get-VBRApplicationBackupJob' -ErrorAction SilentlyContinue)) {
        try {
            Write-PScriboMessage 'Calling Get-VBRApplicationBackupJob Global Cmdlet'
            $script:ApplicationBkjobs = Get-VBRApplicationBackupJob | Sort-Object -Property Name
            # Keep only the latest session of each application backup policy
            foreach ($ApplicationBkjob in $script:ApplicationBkjobs) {
                $script:ApplicationBkjobSessions["$($ApplicationBkjob.Id)"] = Get-VBRApplicationBackupJobSession -Name $ApplicationBkjob.Name | Where-Object { $_.JobId -eq $ApplicationBkjob.Id } | Sort-Object -Property CreationTime -Descending | Select-Object -First 1
            }
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRApplicationBackupJob Global Cmdlet: $($_.Exception.Message)"
        }
    }

    $script:AllPluginBkjobs = $null
    $script:PluginBkjobs = $null
    $script:ApplicationBkjobEnabled = @{}
    if ($InfoLevel.Jobs.Plugin -ge 1 -and (Get-Command 'Get-VBRPluginJob' -ErrorAction SilentlyContinue)) {
        try {
            Write-PScriboMessage 'Calling Get-VBRPluginJob Global Cmdlet'
            $script:AllPluginBkjobs = Get-VBRPluginJob | Sort-Object -Property Name
            # Application backup policies are also returned as one plug-in job per computer ("<policy>\<computer> ..."), skip those
            $script:PluginBkjobs = $script:AllPluginBkjobs | Where-Object {
                $PluginBkjob = $_
                $PluginBkjob.Type -eq 'BackupCopy' -or $PluginBkjob.IsStandalone -or -not ($script:ApplicationBkjobs | Where-Object { $PluginBkjob.Name.StartsWith("$($_.Name)\") })
            }
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRPluginJob Global Cmdlet: $($_.Exception.Message)"
        }
    }

    # Only MongoDB policies return their own state. All other policies are enabled when one of their plug-in jobs is enabled.
    foreach ($ApplicationBkjob in $script:ApplicationBkjobs) {
        $script:ApplicationBkjobEnabled["$($ApplicationBkjob.Id)"] = if ($null -ne $ApplicationBkjob.JobEnabled) {
            [bool]$ApplicationBkjob.JobEnabled
        } elseif ($PolicyPluginBkjobs = $script:AllPluginBkjobs | Where-Object { $_.Name.StartsWith("$($ApplicationBkjob.Name)\") }) {
            $PolicyPluginBkjobs.IsEnabled -contains $true
        }
    }
    #endregion

    #region Backup Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRBackupRepository Global Cmdlet'
        $script:BkRepositories = Get-VBRBackupRepository | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRBackupRepository Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRBackupRepository -ScaleOut Global Cmdlet'
        $script:BkRepositoriesScaleOuts = Get-VBRBackupRepository -ScaleOut | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRBackupRepository Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRRepositoryExtent Global Cmdlet'
        $script:BkRepositoriesExtents = if ($BkRepositoriesScaleOuts) {
            Get-VBRRepositoryExtent -Repository $BkRepositoriesScaleOuts | Sort-Object -Property Name
        }
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRRepositoryExtent Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRObjectStorageRepository Global Cmdlet'
        $script:BkObjectStorageRepo = Get-VBRObjectStorageRepository | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRObjectStorageRepository Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRArchiveObjectStorageRepository Global Cmdlet'
        $script:BkObjectRepoArchives = Get-VBRArchiveObjectStorageRepository | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRArchiveObjectStorageRepository Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBREncryptionKey Global Cmdlet'
        $script:BkEncryptionKey = Get-VBREncryptionKey
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBREncryptionKey Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRCredentials Global Cmdlet'
        $script:BkCredentials = Get-VBRCredentials
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRCredentials Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRCloudProviderCredentials Global Cmdlet'
        $script:BkCloudCredentials = Get-VBRCloudProviderCredentials
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRCloudProviderCredentials Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Storage Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRIsilonHost Global Cmdlet'
        $script:IsilonHosts = Get-VBRIsilonHost
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRIsilonHost Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRIsilonVolume Global Cmdlet'
        $script:IsilonVols = Get-VBRIsilonVolume
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRIsilonVolume Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-NetAppHost Global Cmdlet'
        $script:OntapHosts = Get-NetAppHost
    } catch {
        Write-PScriboMessage -IsWarning "Get-NetAppHost Global Cmdlet: $($_.Exception.Message)"
    }
    try {
        Write-PScriboMessage 'Calling Get-NetAppVolume Global Cmdlet'
        $script:OntapVolumes = Get-NetAppVolume
    } catch {
        Write-PScriboMessage -IsWarning "Get-NetAppVolume Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Replication
    try {
        Write-PScriboMessage 'Calling Get-VBRReplica Global Cmdlet'
        # Get-VBRReplica also queries connected Cloud Connect service providers and can block for
        # several minutes when a provider rejects the connection (#294).
        $script:Replicas = Invoke-VBRCommandWithTimeout -ScriptBlock { Get-VBRReplica } -TimeoutSeconds $(Get-AbrVbrCloudConnectTimeout)
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRReplica Global Cmdlet: $($_.Exception.Message) The report may not list all replicas. A connected Cloud Connect service provider may be unreachable; increase Options.CloudConnectTimeout if needed."
    }
    try {
        Write-PScriboMessage 'Calling Get-VBRFailoverPlan Global Cmdlet'
        # Get-VBRFailoverPlan also queries connected Cloud Connect service providers and can block for
        # several minutes when a provider rejects the connection (#294).
        $script:FailOverPlans = Invoke-VBRCommandWithTimeout -ScriptBlock { Get-VBRFailoverPlan } -TimeoutSeconds $(Get-AbrVbrCloudConnectTimeout)
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRFailoverPlan Global Cmdlet: $($_.Exception.Message) The report may not list all failover plans. A connected Cloud Connect service provider may be unreachable; increase Options.CloudConnectTimeout if needed."
    }
    #endregion

    #region Backup Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRViProxy Global Cmdlet'
        $script:ViBackupProxies = Get-VBRViProxy | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRViProxy Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRHvProxy Global Cmdlet'
        $script:HvBackupProxies = Get-VBRHvProxy | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRHvProxy Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRComputerFileProxyServer Global Cmdlet'
        $script:NasBackupProxies = Get-VBRComputerFileProxyServer | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRComputerFileProxyServer Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRCDPProxy Global Cmdlet'
        $script:CDPBackupProxies = Get-VBRCDPProxy | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRCDPProxy Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRCDPPolicy Global Cmdlet'
        $script:CDPPolicies = Get-VBRCDPPolicy -ErrorAction SilentlyContinue | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRCDPPolicy Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRApplicationGroup Global Cmdlet'
        $script:ApplicationGroups = Get-VBRApplicationGroup
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRApplicationGroup Global Cmdlet: $($_.Exception.Message)"
    }

    try {
        Write-PScriboMessage 'Calling Get-VBRVirtualLab Global Cmdlet'
        $script:VirtualLab = Get-VBRVirtualLab
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRVirtualLab Global Cmdlet: $($_.Exception.Message)"
    }

    if ($InfoLevel.Infrastructure.ServiceProvider -ge 1) {

        try {
            Write-PScriboMessage 'Calling Get-VBRCloudProvider Global Cmdlet'
            $script:ServiceProviders = Invoke-VBRCommandWithTimeout -ScriptBlock { Get-VBRCloudProvider } -TimeoutSeconds $(Get-AbrVbrCloudConnectTimeout) | Sort-Object -Property 'DNSName'
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudProvider Global Cmdlet: $($_.Exception.Message)"
        }
    }
    #endregion

    if ($VbrLicenses | Where-Object { $_.CloudConnect -ne 'Disabled' -and $_.Status -ne 'Expired' }) {
        #region Cloud Connect
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudTenant Global Cmdlet'
            $script:CloudTenants = Get-VBRCloudTenant | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudTenant Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudHardwarePlan Global Cmdlet'
            $script:CloudHardwarePlan = Get-VBRCloudHardwarePlan | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudHardwarePlan Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudGateway Global Cmdlet'
            $script:CloudGateway = Get-VBRCloudGateway | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudGateway Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudGatewayPool Global Cmdlet'
            $script:CloudGatewayPool = Get-VBRCloudGatewayPool | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudGatewayPool Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudPublicIP Global Cmdlet'
            $script:CloudPublicIP = Get-VBRCloudPublicIP | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudPublicIP Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudGatewayCertificate Global Cmdlet'
            $script:CloudGatewayCertificate = Get-VBRCloudGatewayCertificate | Sort-Object -Property Name
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudGatewayCertificate Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudInfrastructureState Global Cmdlet'
            $script:CloudConnectInfraStatus = Get-VBRCloudInfrastructureState
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudInfrastructureState Global Cmdlet: $($_.Exception.Message)"
        }
        try {
            Write-PScriboMessage 'Calling Get-VBRCloudInfrastructureServiceState Global Cmdlet'
            $script:CloudConnectInfraServiceStatus = Get-VBRCloudInfrastructureServiceState
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudInfrastructureServiceState Global Cmdlet: $($_.Exception.Message)"
        }

        try {
            Write-PScriboMessage 'Calling Get-VBRCloudSubTenant Global Cmdlet'
            $script:CloudSubTenants = Get-VBRCloudSubTenant
        } catch {
            Write-PScriboMessage -IsWarning "Get-VBRCloudSubTenant Global Cmdlet: $($_.Exception.Message)"
        }
        #endregion
    }

    #region Backup Infrastructure
    try {
        Write-PScriboMessage 'Calling Get-VBRConfigurationBackupJob Global Cmdlet'
        $script:ConfigurationBackupJob = Get-VBRConfigurationBackupJob | Sort-Object -Property Name
    } catch {
        Write-PScriboMessage -IsWarning "Get-VBRConfigurationBackupJob Global Cmdlet: $($_.Exception.Message)"
    }
    #endregion

    #region Additional report and diagram data
    try { $script:NASProxyServers = Get-VBRNASProxyServer } catch { Write-PScriboMessage -IsWarning "Get-VBRNASProxyServer Cmdlet: $($_.Exception.Message)" }
    try { $script:VbrBackupServerInfo = Get-VBRBackupServerInfo } catch { Write-PScriboMessage -IsWarning "Get-VBRBackupServerInfo Cmdlet: $($_.Exception.Message)" }
    $script:CloudTenantNetworkAppliances = @{}

    try { $script:SNMPOptions = Get-VBRSNMPOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRSNMPOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:SyslogServers = Get-VBRSyslogServer } catch { Write-PScriboMessage -IsWarning "Get-VBRSyslogServer Cmdlet: $($_.Exception.Message)" }
    try { $script:SyslogEventFilters = Get-VBRSyslogEventFilters } catch { Write-PScriboMessage -IsWarning "Get-VBRSyslogEventFilters Cmdlet: $($_.Exception.Message)" }
    try { $script:MalwareDetectionExclusions = Get-VBRMalwareDetectionExclusion } catch { Write-PScriboMessage -IsWarning "Get-VBRMalwareDetectionExclusion Cmdlet: $($_.Exception.Message)" }
    try { $script:VMExclusions = Get-VBRVMExclusion } catch { Write-PScriboMessage -IsWarning "Get-VBRVMExclusion Cmdlet: $($_.Exception.Message)" }
    try { $script:GlobalNotificationOptions = Get-VBRGlobalNotificationOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRGlobalNotificationOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:HistoryOptions = Get-VBRHistoryOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRHistoryOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:StorageLatencyControlOptions = Get-VBRStorageLatencyControlOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRStorageLatencyControlOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:AdvancedLatencyOptions = Get-VBRAdvancedLatencyOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRAdvancedLatencyOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:KMSServers = Get-VBRKMSServer } catch { Write-PScriboMessage -IsWarning "Get-VBRKMSServer Cmdlet: $($_.Exception.Message)" }
    try { $script:MalwareDetectionOptions = Get-VBRMalwareDetectionOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRMalwareDetectionOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:NetworkTrafficRuleOptions = Get-VBRNetworkTrafficRuleOptions } catch { Write-PScriboMessage -IsWarning "Get-VBRNetworkTrafficRuleOptions Cmdlet: $($_.Exception.Message)" }
    try { $script:NetworkTrafficRules = Get-VBRNetworkTrafficRule } catch { Write-PScriboMessage -IsWarning "Get-VBRNetworkTrafficRule Cmdlet: $($_.Exception.Message)" }
    try { $script:PreferredNetworks = Get-VBRPreferredNetwork } catch { Write-PScriboMessage -IsWarning "Get-VBRPreferredNetwork Cmdlet: $($_.Exception.Message)" }
    try { $script:SecurityComplianceAnalyzerResults = Get-VBRSecurityComplianceAnalyzerResults -ErrorAction SilentlyContinue -WarningAction SilentlyContinue -InformationAction SilentlyContinue } catch { Write-PScriboMessage -IsWarning "Get-VBRSecurityComplianceAnalyzerResults Cmdlet: $($_.Exception.Message)" }
    try { $script:UserRoleAssignments = Get-VBRUserRoleAssignment } catch { Write-PScriboMessage -IsWarning "Get-VBRUserRoleAssignment Cmdlet: $($_.Exception.Message)" }
    try { $script:Locations = Get-VBRLocation } catch { Write-PScriboMessage -IsWarning "Get-VBRLocation Cmdlet: $($_.Exception.Message)" }

    $script:LocationByObject = @{}
    foreach ($TapeObject in @($TapeVault)) {
        if ($TapeObject -and $TapeObject.Name) {
            try { $LocationByObject[$TapeObject.Name] = Get-VBRLocation -Object $TapeObject -ErrorAction SilentlyContinue } catch { $LocationByObject[$TapeObject.Name] = $null }
        }
    }

    $script:OntapVolumesByHost = @{}
    foreach ($OntapHost in @($OntapHosts)) {
        if ($OntapHost -and $OntapHost.Name) {
            try { $OntapVolumesByHost[$OntapHost.Name] = @(Get-NetAppVolume -Host $OntapHost) } catch { Write-PScriboMessage -IsWarning "Get-NetAppVolume ($($OntapHost.Name)) Cmdlet: $($_.Exception.Message)" }
        }
    }
    #endregion

}