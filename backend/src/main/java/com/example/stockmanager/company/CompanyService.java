package com.example.stockmanager.company;

import com.example.stockmanager.common.BadRequestException;
import com.example.stockmanager.common.NotFoundException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
public class CompanyService {

    private final CompanyRepository companyRepository;

    public CompanyService(CompanyRepository companyRepository) {
        this.companyRepository = companyRepository;
    }

    @Transactional(readOnly = true)
    public List<CompanyResponse> findAll() {
        return companyRepository.findAll().stream()
                .map(CompanyMapper::toResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public CompanyResponse findById(Long id) {
        return CompanyMapper.toResponse(getCompanyOrThrow(id));
    }

    @Transactional
    public CompanyResponse create(CompanyRequest request) {
        Company company = new Company();
        applyRequest(company, request);
        if (company.getActive() == null) {
            company.setActive(true);
        }
        return CompanyMapper.toResponse(companyRepository.save(company));
    }

    @Transactional
    public CompanyResponse update(Long id, CompanyRequest request) {
        Company company = getCompanyOrThrow(id);
        applyRequest(company, request);
        return CompanyMapper.toResponse(companyRepository.save(company));
    }

    @Transactional
    public void delete(Long id) {
        Company company = getCompanyOrThrow(id);
        companyRepository.delete(company);
    }

    public Company getCompanyOrThrow(Long id) {
        return companyRepository.findById(id)
                .orElseThrow(() -> new NotFoundException("Company not found"));
    }

    private void applyRequest(Company company, CompanyRequest request) {
        company.setName(request.name().trim());
        company.setEmail(request.email());
        company.setPhone(request.phone());
        company.setAddress(request.address());
        if (request.active() != null) {
            company.setActive(request.active());
        }
    }
}
